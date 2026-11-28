import com.itextpdf.kernel.pdf.*;
import com.itextpdf.kernel.geom.PageSize;
import com.itextpdf.signatures.*;
import java.io.*;
import java.nio.file.*;
import java.security.*;
import java.security.cert.*;
import java.security.cert.Certificate;
import java.util.*;
import javax.xml.crypto.*;
import javax.xml.crypto.dsig.*;
import javax.xml.crypto.dsig.dom.DOMValidateContext;
import javax.xml.crypto.dsig.keyinfo.*;
import javax.xml.parsers.DocumentBuilderFactory;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.w3c.dom.*;

/** Independent checks of Semna's output using the libraries MoldSign itself ships. */
public class Interop {
    public static void main(String[] a) throws Exception {
        Security.addProvider(new BouncyCastleProvider());
        switch (a[0]) {
            case "make-objstm" -> makeObjStm(a[1]);
            case "verify-pdf" -> verifyPdf(a[1], Integer.parseInt(a[2]));
            case "verify-xades" -> verifyXades(a[1], a.length > 2 ? a[2] : null);
            case "verify-ltv" -> verifyLtv(a[1], Integer.parseInt(a[2]));
            case "moldsign-make-xades" -> moldsignMake(a[1], a[2], a[3], a[4], a[5], a.length > 6 ? a[6] : null);
            case "names" -> {
                // The issuer text MoldSign's own signing code writes, for every real certificate authority.
                for (var f : new File(a[1]).listFiles()) {
                    File pem = File.createTempFile("cert", ".der"), out = File.createTempFile("sig", ".xml");
                    java.nio.file.Files.copy(f.toPath(), pem.toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
                    moldsignMake(a[2], out.getPath(), "SHA-1", pem.getPath(), a[3], null);
                    var m = java.util.regex.Pattern.compile("<ds:X509IssuerName>([^<]*)<").matcher(java.nio.file.Files.readString(out.toPath()));
                    if (!m.find()) throw new RuntimeException("no issuer name");
                    System.out.println(f.getName() + "\t" + m.group(1));
                    pem.delete(); out.delete();
                }
            }
            case "moldsign-xades" -> moldsignXades(a[1], a[2]);
            case "legacy-encrypt" -> {
                Class<?> c = Class.forName("md.cts.pkcs11.providers.workers.EncryptCMSSymmetricWorker");
                Object w = c.getConstructor(String.class, String.class, String.class, char[].class).newInstance(a[1], a[2], a[3], a[4].toCharArray());
                c.getMethod("call").invoke(w);
                System.out.println("ok legacy " + a[3]);
            }
            case "password-encrypt" -> worker("md.cts.pkcs11.providers.workers.EncryptCMSSymmetricWorker", a[1], a[2], a[3]);
            case "password-decrypt" -> worker("md.cts.pkcs11.providers.workers.DecryptCMSSymmetricWorker", a[1], a[2], a[3]);
            default -> throw new IllegalArgumentException(a[0]);
        }
    }

    static void makeObjStm(String out) throws Exception {
        WriterProperties wp = new WriterProperties().setFullCompressionMode(true);
        try (PdfDocument d = new PdfDocument(new PdfWriter(out, wp))) {
            d.addNewPage(PageSize.A4);
            d.addNewPage(PageSize.A4);
            d.getDocumentInfo().setTitle("Object stream fixture");
        }
        System.out.println("ok objstm fixture");
    }

    static void verifyPdf(String file, int expected) throws Exception {
        try (PdfDocument d = new PdfDocument(new PdfReader(file))) {
            SignatureUtil u = new SignatureUtil(d);
            List<String> names = u.getSignatureNames();
            if (names.size() != expected) throw new RuntimeException("expected " + expected + " signatures, found " + names);
            for (String n : names) {
                PdfPKCS7 p = u.readSignatureData(n, "BC");
                boolean ok = p.verifySignatureIntegrityAndAuthenticity();
                System.out.printf("%s: integrity=%s wholeDoc=%s filter=%s signer=%s hash=%s tsa=%s%n", n, ok, u.signatureCoversWholeDocument(n),
                    p.getFilterSubtype(), p.getSigningCertificate().getSubjectX500Principal().getName(), p.getDigestAlgorithmName(), p.getTimeStampDate() != null ? "yes" : "no");
                if (!ok) throw new RuntimeException("iText rejected " + n);
                if (p.getTimeStampDate() != null && !p.verifyTimestampImprint()) throw new RuntimeException("bad timestamp imprint");
            }
        }
        System.out.println("ok " + file);
    }

    /** iText reads the DSS the way MoldSign's own long-term step wrote it. */
    static void verifyLtv(String file, int expected) throws Exception {
        verifyPdf(file, expected);
        try (PdfDocument d = new PdfDocument(new PdfReader(file))) {
            PdfDictionary dss = d.getCatalog().getPdfObject().getAsDictionary(PdfName.DSS);
            if (dss == null) throw new RuntimeException("no DSS");
            PdfArray ocsps = dss.getAsArray(PdfName.OCSPs), crls = dss.getAsArray(PdfName.CRLs), certs = dss.getAsArray(PdfName.Certs);
            PdfDictionary vri = dss.getAsDictionary(PdfName.VRI);
            for (int i = 0; ocsps != null && i < ocsps.size(); i++) if (ocsps.getAsStream(i).getBytes().length == 0) throw new RuntimeException("empty OCSP stream");
            for (int i = 0; crls != null && i < crls.size(); i++) {
                java.security.cert.CertificateFactory.getInstance("X.509").generateCRL(new java.io.ByteArrayInputStream(crls.getAsStream(i).getBytes()));
            }
            if (vri == null || vri.size() != expected) throw new RuntimeException("VRI entries " + (vri == null ? 0 : vri.size()));
            // Each VRI key must be the SHA-1 of a signature's Contents, the rule PDF readers rely on.
            SignatureUtil u = new SignatureUtil(d);
            for (String n : u.getSignatureNames()) {
                byte[] raw = u.getSignature(n).getContents().getValueBytes();
                String key = java.util.HexFormat.of().withUpperCase().formatHex(java.security.MessageDigest.getInstance("SHA-1").digest(raw));
                if (vri.get(new PdfName(key)) == null) throw new RuntimeException("no VRI entry for " + n);
            }
            System.out.println("ltv ocsps=" + (ocsps == null ? 0 : ocsps.size()) + " crls=" + (crls == null ? 0 : crls.size()) + " certs=" + (certs == null ? 0 : certs.size()) + " vri=" + vri.size());
        }
    }

    static void verifyXades(String file, String baseDir) throws Exception {
        validate(file, baseDir, XMLSignatureFactory.getInstance("DOM"), "JDK");
        System.out.println("ok " + file);
    }

    static void validate(String file, String baseDir, XMLSignatureFactory fac, String engine) throws Exception {
        DocumentBuilderFactory f = DocumentBuilderFactory.newInstance();
        f.setNamespaceAware(true);
        f.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
        Document doc = f.newDocumentBuilder().parse(new File(file));
        NodeList all = doc.getElementsByTagName("*");
        for (int i = 0; i < all.getLength(); i++) {
            Element e = (Element) all.item(i);
            if (e.hasAttribute("Id")) e.setIdAttribute("Id", true);
        }
        NodeList sigs = doc.getElementsByTagNameNS(XMLSignature.XMLNS, "Signature");
        if (sigs.getLength() == 0) throw new RuntimeException("no signature");
        for (int i = 0; i < sigs.getLength(); i++) {
            DOMValidateContext ctx = new DOMValidateContext(new KeySelector() {
                public KeySelectorResult select(KeyInfo ki, Purpose p, AlgorithmMethod m, XMLCryptoContext c) throws KeySelectorException {
                    for (Object o : ki.getContent()) if (o instanceof X509Data x) for (Object v : x.getContent())
                        if (v instanceof X509Certificate cert) return () -> cert.getPublicKey();
                    throw new KeySelectorException("no certificate");
                }
            }, sigs.item(i));
            ctx.setProperty("org.jcp.xml.dsig.secureValidation", Boolean.FALSE);
            if (baseDir != null) {
                URIDereferencer std = fac.getURIDereferencer();
                ctx.setURIDereferencer((ref, c) -> {
                    String uri = ref.getURI();
                    if (uri.startsWith("#")) return std.dereference(ref, c);
                    try {
                        String name = java.net.URLDecoder.decode(uri, "UTF-8");
                        return new OctetStreamData(new FileInputStream(new File(baseDir, name)));
                    } catch (IOException e) { throw new URIReferenceException(e); }
                });
            }
            XMLSignature s = fac.unmarshalXMLSignature(ctx);
            boolean ok = s.validate(ctx);
            System.out.println(engine + " signature " + i + " core validity=" + ok + " references=" + s.getSignedInfo().getReferences().size());
            if (!ok) throw new RuntimeException(engine + " rejected signature " + i);
        }
    }

    /** Runs MoldSign's real IAIK XAdES reader and verifier over a Semna signature file. */
    static void moldsignXades(String signature, String signedFile) throws Exception {
        Class.forName("iaik.security.provider.IAIK").getMethod("addAsProvider").invoke(null);
        Object provider = Class.forName("md.cts.cryptography.providers.DefaultSecurityOperationsProvider").getDeclaredConstructor().newInstance();
        Class<?> spBase = Class.forName("md.cts.cryptography.providers.SecurityOperationProvider");
        Class<?> info = Class.forName("md.cts.pkcs11.providers.workers.XAdESSignatureInfoWorker");
        Object container = info.getConstructor(spBase, String.class).newInstance(provider, signature);
        Object model = info.getMethod("call").invoke(container);
        List<?> sigs = (List<?>) model.getClass().getMethod("getSignatures").invoke(model);
        System.out.println("IAIK read " + sigs.size() + " signature(s)");
        // MoldSign's worker refuses the disposable test CA at its trust check, as it should. So the signature
        // itself is checked by the same IAIK engine the worker uses, without that trust step.
        Provider xsec = (Provider) Class.forName("iaik.xml.crypto.XSecProvider").getDeclaredConstructor().newInstance();
        Security.addProvider(xsec);
        Class.forName("iaik.xml.crypto.XSecProvider").getMethod("setDelegationProvider", String.class, String.class)
            .invoke(null, "Signature.SHA256withRSA", "IAIK");
        validate(signature, new File(signedFile).getParent(), XMLSignatureFactory.getInstance("DOM", xsec), "IAIK");
        System.out.println("ok moldsign verifier");
    }

    /** Makes an embedded XAdES with MoldSign's own code and a test key, in the steps its signing worker takes. */
    static void moldsignMake(String input, String output, String algorithm, String certPem, String keyPk8, String tsa) throws Exception {
        Class.forName("iaik.security.provider.IAIK").getMethod("addAsProvider").invoke(null);
        var provider = new md.cts.cryptography.providers.DefaultSecurityOperationsProvider();
        var xsec = provider.configureXsecProvider(algorithm);
        var cert = (X509Certificate) java.security.cert.CertificateFactory.getInstance("X.509").generateCertificate(new java.io.FileInputStream(certPem));
        var key = java.security.KeyFactory.getInstance("RSA").generatePrivate(new java.security.spec.PKCS8EncodedKeySpec(java.nio.file.Files.readAllBytes(new File(keyPk8).toPath())));
        iaik.xml.crypto.XSecProvider.setDelegationProvider("Signature." + ("SHA-1".equals(algorithm) ? "SHA1" : "SHA256") + "withRSA", "SunRsaSign");
        iaik.utils.RFC2253NameParser.register("organizationIdentifier", new iaik.asn1.ObjectID("2.5.4.97"));
        var sf = new md.cts.pkcs11.providers.workers.signatures.SignatureFile();
        var si = sf.createNewSignature(xsec);
        si.setSignAlgorithmName(algorithm);
        File f = new File(input);
        var objects = new java.util.ArrayList<javax.xml.crypto.XMLStructure>();
        objects.add(si.addFileObject(sf, f));
        var formats = new java.util.ArrayList<iaik.xml.crypto.xades.DataObjectFormat>();
        formats.add(si.prepareDataObjectProperties(f.getName()));
        var hashes = new java.util.HashMap<File, byte[]>();
        hashes.put(f, java.security.MessageDigest.getInstance(algorithm).digest(java.nio.file.Files.readAllBytes(f.toPath())));
        var info = si.prepareSignInfoEnveloping(hashes);
        var ki = si.prepareKeyInfo(cert);
        var qp = si.prepareQualifyingProperties(cert, formats);
        si.prepareSignature(qp, objects, info, ki);
        var context = si.sign(key, sf.getContainerNode());
        if (tsa != null) {
            // MoldSign's addTimeStamp, with only the server address changed so that it stays on this machine.
            Class<?> c = si.getClass();
            java.util.function.Function<String, Object> field = n -> {
                try { var d = c.getDeclaredField(n); d.setAccessible(true); return d.get(si); } catch (Exception e) { throw new RuntimeException(e); }
            };
            var qfac = (iaik.xml.crypto.xades.QualifyingPropertiesFactory) field.apply("qfac");
            var sfac = (javax.xml.crypto.dsig.XMLSignatureFactory) field.apply("sfac");
            var method = sfac.newCanonicalizationMethod("http://www.w3.org/TR/2001/REC-xml-c14n-20010315", (javax.xml.crypto.dsig.spec.C14NMethodParameterSpec) null);
            var stamp = qfac.newSignatureTimeStamp(method, "SignatureTimeStamp-" + field.apply("BASIC_ID"), null);
            var ext = new iaik.xml.crypto.xades.dom.DOMExtensionContext(context);
            ext.put("iaik.xml.crypto.xades.timestamp.TimeStampProcessor", new md.cts.sim.HTTPTSPTimeStampProcessorSI(tsa, 1200, iaik.asn1.structures.AlgorithmID.sha256));
            ((iaik.xml.crypto.xades.XAdESSignature) field.apply("signature")).appendSignatureTimeStamp(stamp, ext);
        }
        sf.writeToFile(new File(output));
        System.out.println("ok moldsign made " + output);
    }

    /** Runs MoldSign's real password workers, which have no token dependency. */
    static void worker(String cls, String in, String out, String password) throws Exception {
        Class<?> c = Class.forName(cls);
        Object w;
        if (cls.contains("Encrypt")) {
            Class<?> model = Class.forName("md.cts.moldsign.transferobjects.models.EncryptDecryptFileSymmetricInputModel");
            Object m = model.getDeclaredConstructor().newInstance();
            model.getMethod("setFilePath", String.class).invoke(m, in);
            model.getMethod("setSaveFileTo", String.class).invoke(m, out);
            model.getMethod("setPassword", String.class).invoke(m, password);
            model.getMethod("setAlgorithm", String.class).invoke(m, "256bit_AES");
            w = c.getConstructors()[0].getParameterCount() == 1 ? c.getConstructors()[0].newInstance(m)
              : c.getConstructors()[0].newInstance(in, out, "256bit_AES", password.toCharArray());
        } else {
            w = c.getConstructor(String.class, String.class, char[].class).newInstance(in, out, password.toCharArray());
        }
        c.getMethod("call").invoke(w);
        System.out.println("ok " + cls.substring(cls.lastIndexOf('.') + 1) + " -> " + out);
    }
}
