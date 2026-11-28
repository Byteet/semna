#!/bin/zsh
# OPTIONAL cross-check, not needed to build or test Semna.
# Validates Semna's output with the Java libraries MoldSign ships (iText, BouncyCastle, IAIK workers)
# and the JDK's XMLDSig engine. Needs MoldSign Desktop Suite, installed by you from STISC (semnatura.md),
# an arm64 JDK and OpenSSL. MoldSign's libraries are read in place and never copied into this repository.
# Set MOLDSIGN_LIB if MoldSign's lib folder is elsewhere. Touches no token.
set -e
cd "$(dirname "$0")/.."
LIB=${MOLDSIGN_LIB:-/Applications/STISC/MoldSign/lib}
if [ ! -d "$LIB" ]; then
  echo "MoldSign's libraries were not found at $LIB."
  echo "This check is optional. Install MoldSign from STISC, or set MOLDSIGN_LIB to its lib folder."
  exit 1
fi
WORK=interop/work; mkdir -p $WORK/classes
CP="$WORK/classes:$LIB/*"
javac -nowarn -cp "$CP" -d $WORK/classes interop/Interop.java 2>&1 | grep -v '^Note' || true
run() { java -Dorg.slf4j.simpleLogger.defaultLogLevel=error -cp "$CP" Interop "$@" 2>&1 | grep -v -E 'SLF4J|INFO|WARNING' ; return ${pipestatus[1]} }

echo "== fixtures"
run make-objstm $WORK/fixture-objstm.pdf
swift build --product MockToken 2>&1 | tail -1
[ -f $WORK/password-plain.bin ] || swift test --filter testPasswordRoundTripAllSizes >/dev/null
run password-encrypt $WORK/password-plain.bin $WORK/password-moldsign.bin interop

print -n "legacy secret" > $WORK/legacy-plain.bin
for alg in 3_KeyTripleDES_CBC DES_CBC RC2_CBC; do run legacy-encrypt $PWD/$WORK/legacy-plain.bin $PWD/$WORK/legacy-$alg.p7m $alg interop; done

echo "== unit suite, now with MoldSign-made files"
UNIT=$(swift test 2>&1 | grep -E 'error:|Executed .* tests' || true)
print -r -- "$UNIT" | tail -6
if print -r -- "$UNIT" | grep -q 'error:'; then echo "UNIT TESTS FAILED"; exit 1; fi

echo "== iText (MoldSign's PDF library) validates Semna's PDFs"
run verify-pdf $WORK/signed-visible.pdf 1
run verify-pdf $WORK/signed-twice.pdf 2
run verify-pdf $WORK/signed-timestamped.pdf 1
run verify-pdf $WORK/signed-objstm.pdf 2

echo "== iText reads Semna's long-term validation data"
run verify-ltv $WORK/signed-ltv.pdf 1
run verify-ltv $WORK/signed-ltv-twice.pdf 2
run verify-ltv $WORK/signed-ltv-objstm.pdf 1

echo "== JDK XMLDSig validates Semna's XAdES"
run verify-xades $WORK/xades-detached.xml $WORK
run verify-xades $WORK/xades-embedded.xml

echo "== MoldSign's own IAIK verifier reads Semna's XAdES"
run moldsign-xades $WORK/xades-detached.xml "$WORK/contract ș.txt"
run moldsign-xades $WORK/xades-embedded.xml "$WORK/contract ș.txt"
run moldsign-xades $WORK/xades-challenge.xml "$WORK/contract ș.txt"
run verify-xades $WORK/xades-challenge.xml

echo "== counter-signatures and XAdES-C through the JDK and MoldSign's IAIK engine"
for f in xades-counter xades-counter-twice xades-complete; do
  run verify-xades $WORK/$f.xml $WORK
  run moldsign-xades $WORK/$f.xml "$WORK/contract.txt"
done
run verify-xades $WORK/xades-counter-embedded.xml
run moldsign-xades $WORK/xades-counter-embedded.xml "$WORK/contract.txt"

echo "== a SHA-1 sign-in signature through the JDK and MoldSign's IAIK engine"
run verify-xades $WORK/xades-sha1.xml
run moldsign-xades $WORK/xades-sha1.xml "$WORK/contract.txt"

echo "== Semna's website signatures have the shape MoldSign's own code produces"
TSA=$WORK/tsa; rm -rf $TSA; mkdir -p $TSA; print -n "01" > $TSA/serial
openssl req -newkey rsa:2048 -nodes -keyout $TSA/tsa.key -subj "/C=MD/O=Semna Tests/CN=Test TSA" -out $TSA/tsa.csr 2>/dev/null
printf 'keyUsage=critical,digitalSignature\nextendedKeyUsage=critical,timeStamping\n' > $TSA/ext.cnf
openssl x509 -req -in $TSA/tsa.csr -CA $WORK/pki/ca.pem -CAkey $WORK/pki/ca.key -CAcreateserial -days 30 -extfile $TSA/ext.cnf -out $TSA/tsa.pem 2>/dev/null
cat > $TSA/tsa.cnf <<CNF
[tsa1]
dir = $PWD/$TSA
serial = $PWD/$TSA/serial
crypto_device = builtin
signer_cert = $PWD/$TSA/tsa.pem
certs = $PWD/$TSA/tsa.pem
signer_key = $PWD/$TSA/tsa.key
signer_digest = sha256
default_policy = 1.2.3.4
digests = sha1, sha256
ess_cert_id_chain = no
ess_cert_id_alg = sha256
CNF
openssl pkcs8 -topk8 -nocrypt -in $WORK/pki/leaf.key -outform DER -out $TSA/leaf.p8 2>/dev/null
print -n "12345678901234567890" > $TSA/signData_1001_src.tmp
node interop/local-tsa.mjs $PWD/$TSA & TSA_PID=$!
sleep 1
run moldsign-make-xades $TSA/signData_1001_src.tmp $TSA/moldsign.xml SHA-1 $WORK/pki/leaf.pem $TSA/leaf.p8
run moldsign-make-xades $TSA/signData_1001_src.tmp $TSA/moldsign-t.xml SHA-1 $WORK/pki/leaf.pem $TSA/leaf.p8 http://127.0.0.1:18999/
kill $TSA_PID 2>/dev/null || true
node interop/compare-xades.mjs $TSA/moldsign.xml $WORK/semna-compare.xml
node interop/compare-xades.mjs $TSA/moldsign-t.xml $WORK/semna-compare-t.xml

echo "== names in signatures are written as MoldSign's library writes them, for every real authority"
run names $WORK/anchors $TSA/signData_1001_src.tmp $TSA/leaf.p8 | grep -aE '^[0-9a-f]{64}' | sort -u > $WORK/names-moldsign.txt
sort -u $WORK/names-semna.txt > $WORK/names-semna-sorted.txt
diff $WORK/names-moldsign.txt $WORK/names-semna-sorted.txt
echo "same, $(wc -l < $WORK/names-moldsign.txt | tr -d ' ') authorities"

echo "== every signing algorithm, PDF through iText, XAdES through the JDK and IAIK, CAdES through OpenSSL"
for a in pkcs1-sha256 pkcs1-sha384 pkcs1-sha512 pss-sha256 pss-sha384 pss-sha512; do
  run verify-pdf $WORK/matrix-$a.pdf 1 | tail -1
  run verify-xades $WORK/matrix-$a.xml $WORK | tail -1
  run moldsign-xades $WORK/matrix-$a.xml $WORK/matrix.txt | tail -1
  openssl cms -verify -binary -inform DER -in $WORK/matrix-$a.p7s -content $WORK/matrix.txt -CAfile $WORK/pki/ca.pem -purpose any -out /dev/null
  openssl cms -verify -binary -inform DER -in $WORK/matrix-$a.p7m -CAfile $WORK/pki/ca.pem -purpose any -out /dev/null
done

echo "== MoldSign's own password worker opens a Semna file"
rm -f $WORK/password-roundtrip.bin
run password-decrypt $WORK/password-semna.bin $WORK/password-roundtrip.bin interop
cmp $WORK/password-plain.bin $WORK/password-roundtrip.bin && echo "ok identical bytes"

echo "== OpenSSL reads Semna's CMS envelope"
openssl cms -decrypt -binary -inform DER -in $WORK/envelope-semna.p7m -recip $WORK/pki/leaf.pem -inkey $WORK/pki/leaf.key
echo
echo "ALL INTEROP CHECKS PASSED"
