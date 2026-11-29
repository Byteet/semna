// Test-only PKCS#11 module. One slot, one RSA key held in software.
// Configured by MOCK_TOKEN_DIR containing key.der (PKCS#1) and cert.der.
// PINs: user 1234, SO 87654321. Three wrong attempts lock, like real tokens.
#include "mocktoken.h"
#include <CoreFoundation/CoreFoundation.h>
#include <Security/Security.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "../CPKCS11/include/cpkcs11.h"

#define OK 0x0UL
#define BAD_ARGS 0x7UL
#define ATTR_INVALID 0x12UL
#define OP_NOT_INIT 0x91UL
#define PIN_INCORRECT 0xA0UL
#define PIN_LOCKED 0xA4UL
#define NOT_LOGGED_IN 0x101UL
#define ALREADY_LOGGED_IN 0x100UL
#define BUFFER_TOO_SMALL 0x150UL
#define DATA_LEN_RANGE 0x21UL
#define DEVICE_REMOVED 0x32UL
#define CERT_HANDLE 1UL
#define KEY_HANDLE 2UL
#define EXTRA_CERT_HANDLE 3UL

static CK_FUNCTION_LIST fl;
static SecKeyRef key;
static unsigned char cert[8192];
static CK_ULONG certLen;
// Optional second certificate with no key, from MOCK_TOKEN_EXTRA_CERT, for screens that list several certificates.
static unsigned char extraCert[8192];
static CK_ULONG extraCertLen;
static char userPin[64] = "1234", soPin[64] = "87654321";
static int userTries = 3, soTries = 3, loggedIn, ctxAuthed, findPos;
static CK_ATTRIBUTE_TYPE findClass;
static int present = 1;
static int alwaysAuth(void) { return getenv("MOCK_TOKEN_ALWAYS_AUTH") != NULL; }
// MOCK_TOKEN_PRESENCE_FILE: the token is plugged in only while this file exists, so a test can unplug it at any time.
static int unplugged(void) { const char *f = getenv("MOCK_TOKEN_PRESENCE_FILE"); return f && access(f, F_OK) != 0; }
// MOCK_TOKEN_SIGN_DELAY_MS: each signature takes this long, so a test can act while signing is in progress.
static void signDelay(void) { const char *d = getenv("MOCK_TOKEN_SIGN_DELAY_MS"); if (d) usleep((useconds_t)atoi(d) * 1000); }
int mocktoken_linked(void) { return 1; }

static CK_RV init(void *a) {
    (void)a;
    const char *dir = getenv("MOCK_TOKEN_DIR");
    if (!dir) { present = 0; return OK; }
    char p[1024]; snprintf(p, sizeof p, "%s/cert.der", dir);
    FILE *f = fopen(p, "rb"); if (!f) { present = 0; return OK; }
    certLen = fread(cert, 1, sizeof cert, f); fclose(f);
    const char *extra = getenv("MOCK_TOKEN_EXTRA_CERT");
    FILE *ef = extra ? fopen(extra, "rb") : NULL;
    extraCertLen = ef ? fread(extraCert, 1, sizeof extraCert, ef) : 0;
    if (ef) fclose(ef);
    snprintf(p, sizeof p, "%s/key.der", dir);
    f = fopen(p, "rb"); if (!f) { present = 0; return OK; }
    unsigned char kb[8192]; size_t kl = fread(kb, 1, sizeof kb, f); fclose(f);
    CFDataRef d = CFDataCreate(NULL, kb, (CFIndex)kl);
    const void *ks[] = { kSecAttrKeyType, kSecAttrKeyClass };
    const void *vs[] = { kSecAttrKeyTypeRSA, kSecAttrKeyClassPrivate };
    CFDictionaryRef opts = CFDictionaryCreate(NULL, ks, vs, 2, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    key = SecKeyCreateWithData(d, opts, NULL);
    CFRelease(d); CFRelease(opts);
    return OK;
}
static CK_RV fin(void *a) { (void)a; loggedIn = 0; return OK; }
static int slotRaceFlip;
static CK_RV slots(CK_BBOOL tp, CK_SLOT_ID *l, CK_ULONG *n) {
    (void)tp;
    // MOCK_TOKEN_SLOT_RACE: every other filling call acts as if a reader appeared since the count was asked.
    if (l && getenv("MOCK_TOKEN_SLOT_RACE")) {
        slotRaceFlip = !slotRaceFlip;
        if (slotRaceFlip) { *n = 1; return BUFFER_TOO_SMALL; }
    }
    if (l && *n < 1) { *n = 1; return BUFFER_TOO_SMALL; }
    if (l) l[0] = 7;
    *n = 1;
    return OK;
}
static CK_RV slotInfo(CK_SLOT_ID s, CK_SLOT_INFO *i) {
    (void)s; memset(i, ' ', sizeof *i);
    memcpy(i->slotDescription, "Mock Reader", 11); i->flags = present && !unplugged() ? 1 : 0;
    i->hardwareVersion = (CK_VERSION){1, 0}; i->firmwareVersion = (CK_VERSION){1, 0};
    return OK;
}
static CK_RV tokenInfo(CK_SLOT_ID s, CK_TOKEN_INFO *t) {
    (void)s;
    if (unplugged()) return 0xE0UL; // CKR_TOKEN_NOT_PRESENT
    memset(t, ' ', sizeof *t);
    memcpy(t->label, "Mock Token", 10); memcpy(t->manufacturerID, "Semna Tests", 11);
    memcpy(t->model, "MK1", 3); memcpy(t->serialNumber, "0001", 4);
    t->flags = 0x00000400UL; // CKF_TOKEN_INITIALIZED
    if (userTries == 2) t->flags |= 0x00010000UL;
    if (userTries == 1) t->flags |= 0x00020000UL;
    if (userTries == 0) t->flags |= 0x00040000UL;
    if (soTries == 0) t->flags |= 0x00400000UL;
    t->ulMinPinLen = 4; t->ulMaxPinLen = 32;
    t->ulTotalPublicMemory = 64000; t->ulFreePublicMemory = 32000; t->ulTotalPrivateMemory = 8000; t->ulFreePrivateMemory = 4000;
    t->hardwareVersion.major = 2; t->hardwareVersion.minor = 1; t->firmwareVersion.major = 3; t->firmwareVersion.minor = 4;
    if (getenv("MOCK_TOKEN_UNKNOWN_PIN_LIMITS")) { t->ulMinPinLen = (CK_ULONG)-1; t->ulMaxPinLen = (CK_ULONG)-1; }
    return OK;
}
static CK_RV openS(CK_SLOT_ID s, CK_FLAGS f, void *a, void *b, CK_SESSION_HANDLE *h) { (void)s;(void)f;(void)a;(void)b; *h = 42; return OK; }
static CK_RV closeS(CK_SESSION_HANDLE h) { (void)h; return OK; }
static int eq(const char *want, CK_BYTE *got, CK_ULONG n) { return strlen(want) == n && memcmp(want, got, n) == 0; }
static CK_RV login(CK_SESSION_HANDLE h, CK_USER_TYPE t, CK_BYTE *p, CK_ULONG n) {
    (void)h;
    if (unplugged()) return 0x32UL; // CKR_DEVICE_REMOVED
    if (t == 0) { // SO
        if (soTries == 0) return PIN_LOCKED;
        if (!eq(soPin, p, n)) { soTries--; return soTries ? PIN_INCORRECT : PIN_LOCKED; }
        soTries = 3; loggedIn = 2; return OK;
    }
    if (userTries == 0) return PIN_LOCKED;
    if (t == 1 && loggedIn == 1) return ALREADY_LOGGED_IN;
    if (!eq(userPin, p, n)) { userTries--; return userTries ? PIN_INCORRECT : PIN_LOCKED; }
    userTries = 3;
    if (t == 2) ctxAuthed = 1; else loggedIn = 1;
    return OK;
}
static CK_RV logout(CK_SESSION_HANDLE h) { (void)h; loggedIn = 0; return OK; }
static CK_RV setPin(CK_SESSION_HANDLE h, CK_BYTE *o, CK_ULONG ol, CK_BYTE *n, CK_ULONG nl) {
    (void)h;
    if (loggedIn == 2) {
        if (!eq(soPin, o, ol)) return PIN_INCORRECT;
        if (nl < 4 || nl > 32) return 0xA2UL;
        memcpy(soPin, n, nl); soPin[nl] = 0;
        return OK;
    }
    if (getenv("MOCK_TOKEN_SETPIN_LOGIN") && loggedIn != 1) return NOT_LOGGED_IN;
    if (getenv("MOCK_TOKEN_REJECT_NEW_PIN") && eq(userPin, o, ol)) return 0xA1UL;
    if (userTries == 0) return PIN_LOCKED;
    if (!eq(userPin, o, ol)) { userTries--; return userTries ? PIN_INCORRECT : PIN_LOCKED; }
    if (nl < 4 || nl > 32) return 0xA2UL;
    memcpy(userPin, n, nl); userPin[nl] = 0; userTries = 3;
    return OK;
}
static CK_RV initPin(CK_SESSION_HANDLE h, CK_BYTE *n, CK_ULONG nl) {
    (void)h;
    if (loggedIn != 2) return NOT_LOGGED_IN;
    if (nl < 4 || nl > 32) return 0xA2UL;
    memcpy(userPin, n, nl); userPin[nl] = 0; userTries = 3;
    return OK;
}
static CK_RV getAttr(CK_SESSION_HANDLE h, CK_OBJECT_HANDLE o, CK_ATTRIBUTE *a, CK_ULONG n) {
    (void)h; CK_RV rv = OK;
    static CK_BYTE id[] = {0xAB, 0xCD};
    for (CK_ULONG i = 0; i < n; i++) {
        const void *v = NULL; CK_ULONG l = 0; CK_BBOOL b;
        switch (a[i].type) {
            case 0x11: if (o == CERT_HANDLE) { v = cert; l = certLen; } else if (o == EXTRA_CERT_HANDLE) { v = extraCert; l = extraCertLen; } break; // CKA_VALUE
            case 0x102: if (o == EXTRA_CERT_HANDLE) { v = id; l = 1; } else { v = id; l = 2; } break; // CKA_ID
            case 0x3: v = "Mock Certificate"; l = 16; break; // CKA_LABEL
            case 0x202: b = alwaysAuth() ? 1 : 0; v = &b; l = 1; break; // CKA_ALWAYS_AUTHENTICATE
            default: break;
        }
        if (!v) { a[i].ulValueLen = (CK_ULONG)-1; rv = ATTR_INVALID; continue; }
        // As the standard requires: never write past the caller's buffer, say how much is needed instead.
        if (a[i].pValue && a[i].ulValueLen < l) { a[i].ulValueLen = (CK_ULONG)-1; rv = BUFFER_TOO_SMALL; continue; }
        if (a[i].pValue) memcpy(a[i].pValue, v, l);
        a[i].ulValueLen = l;
    }
    return rv;
}
static CK_RV findInit(CK_SESSION_HANDLE h, CK_ATTRIBUTE *a, CK_ULONG n) {
    (void)h; findClass = (CK_ULONG)-1; findPos = 0;
    for (CK_ULONG i = 0; i < n; i++) if (a[i].type == 0) findClass = *(CK_ULONG *)a[i].pValue;
    return OK;
}
static CK_RV find(CK_SESSION_HANDLE h, CK_OBJECT_HANDLE *o, CK_ULONG m, CK_ULONG *c) {
    (void)h; *c = 0;
    if (findPos || m == 0) return OK;
    if (findClass == 1) {
        o[0] = CERT_HANDLE; *c = 1;
        if (extraCertLen && m > 1) { o[1] = EXTRA_CERT_HANDLE; *c = 2; }
    }
    else if (findClass == 3 && loggedIn == 1) { o[0] = KEY_HANDLE; *c = 1; }
    findPos = 1;
    return OK;
}
static CK_RV findFin(CK_SESSION_HANDLE h) { (void)h; return OK; }
static int opActive;
static CK_MECHANISM_TYPE signMech, pssHash;
static CK_RV signInit(CK_SESSION_HANDLE h, CK_MECHANISM *m, CK_OBJECT_HANDLE o) {
    (void)h;
    if (o != KEY_HANDLE || loggedIn != 1) return NOT_LOGGED_IN;
    signMech = m->mechanism;
    if (signMech == 0x0DUL) {
        if (!m->pParameter || m->ulParameterLen != sizeof(CK_RSA_PKCS_PSS_PARAMS)) return 0x71UL;
        pssHash = ((CK_RSA_PKCS_PSS_PARAMS *)m->pParameter)->hashAlg;
    }
    opActive = 1; ctxAuthed = 0;
    return OK;
}
static CK_RV mechanisms(CK_SLOT_ID s, CK_MECHANISM_TYPE *l, CK_ULONG *n) {
    (void)s;
    CK_ULONG count = getenv("MOCK_TOKEN_NO_PSS") ? 1 : 2;
    if (l && *n >= count) { l[0] = 1; if (count == 2) l[1] = 0x0D; }
    *n = count;
    return OK;
}
static CK_RV sign(CK_SESSION_HANDLE h, CK_BYTE *d, CK_ULONG dl, CK_BYTE *s, CK_ULONG *sl) {
    (void)h;
    if (!key) return 0x5UL;
    size_t size = SecKeyGetBlockSize(key);
    if (!s) { *sl = size; return OK; }
    if (!opActive) return OP_NOT_INIT;
    signDelay();
    if (unplugged()) { opActive = 0; return DEVICE_REMOVED; }
    // MOCK_TOKEN_REMOVE_ON_SIGN: the token is pulled out after the PIN check, while the signature is being made.
    if (getenv("MOCK_TOKEN_REMOVE_ON_SIGN")) { opActive = 0; return DEVICE_REMOVED; }
    if (*sl < size) { *sl = size; return BUFFER_TOO_SMALL; }
    if (signMech != 0x0DUL && dl + 11 > size) { opActive = 0; return DATA_LEN_RANGE; }
    if (alwaysAuth() && !ctxAuthed) return 0x114UL; // CKR_USER_NOT_LOGGED_IN style failure
    if (signMech == 0x0DUL) {
        SecKeyAlgorithm alg = pssHash == 0x250UL ? kSecKeyAlgorithmRSASignatureDigestPSSSHA256
            : pssHash == 0x260UL ? kSecKeyAlgorithmRSASignatureDigestPSSSHA384 : kSecKeyAlgorithmRSASignatureDigestPSSSHA512;
        CFDataRef in = CFDataCreate(NULL, d, (CFIndex)dl);
        CFErrorRef e = NULL;
        CFDataRef out = SecKeyCreateSignature(key, alg, in, &e);
        CFRelease(in); opActive = 0;
        if (!out) return 0x5UL;
        memcpy(s, CFDataGetBytePtr(out), (size_t)CFDataGetLength(out)); *sl = (CK_ULONG)CFDataGetLength(out);
        CFRelease(out);
        return OK;
    }
    unsigned char *em = malloc(size);
    em[0] = 0; em[1] = 1; memset(em + 2, 0xFF, size - dl - 3); em[size - dl - 1] = 0; memcpy(em + size - dl, d, dl);
    CFDataRef in = CFDataCreate(NULL, em, (CFIndex)size); free(em);
    CFErrorRef e = NULL;
    CFDataRef out = SecKeyCreateSignature(key, kSecKeyAlgorithmRSASignatureRaw, in, &e);
    CFRelease(in); opActive = 0;
    if (!out) return 0x5UL;
    memcpy(s, CFDataGetBytePtr(out), (size_t)CFDataGetLength(out)); *sl = (CK_ULONG)CFDataGetLength(out);
    CFRelease(out);
    return OK;
}
static CK_RV decInit(CK_SESSION_HANDLE h, CK_MECHANISM *m, CK_OBJECT_HANDLE o) {
    (void)h; (void)m;
    if (o != KEY_HANDLE || loggedIn != 1) return NOT_LOGGED_IN;
    opActive = 1;
    return OK;
}
static CK_RV dec(CK_SESSION_HANDLE h, CK_BYTE *d, CK_ULONG dl, CK_BYTE *o, CK_ULONG *ol) {
    (void)h;
    if (!opActive) return OP_NOT_INIT;
    CFDataRef in = CFDataCreate(NULL, d, (CFIndex)dl);
    CFErrorRef e = NULL;
    CFDataRef out = SecKeyCreateDecryptedData(key, kSecKeyAlgorithmRSAEncryptionPKCS1, in, &e);
    CFRelease(in);
    if (!out) { opActive = 0; return 0x40UL; }
    CK_ULONG n = (CK_ULONG)CFDataGetLength(out);
    if (!o) { *ol = n; CFRelease(out); return OK; }
    if (*ol < n) { *ol = n; CFRelease(out); return BUFFER_TOO_SMALL; }
    memcpy(o, CFDataGetBytePtr(out), n); *ol = n; CFRelease(out); opActive = 0;
    return OK;
}
static CK_RV getInfo(CK_INFO *i) { memset(i, ' ', sizeof *i); i->cryptokiVersion = (CK_VERSION){2, 40}; memcpy(i->manufacturerID, "Semna Tests", 11); memcpy(i->libraryDescription, "Mock", 4); i->flags = 0; i->libraryVersion = (CK_VERSION){1, 0}; return OK; }

CK_RV C_GetFunctionList(CK_FUNCTION_LIST **p) {
    fl.version = (CK_VERSION){2, 40};
    fl.C_Initialize = init; fl.C_Finalize = fin; fl.C_GetInfo = getInfo; fl.C_GetFunctionList = C_GetFunctionList;
    fl.C_GetSlotList = slots; fl.C_GetSlotInfo = slotInfo; fl.C_GetTokenInfo = tokenInfo;
    fl.C_GetMechanismList = mechanisms;
    fl.C_InitPIN = initPin; fl.C_SetPIN = setPin; fl.C_OpenSession = openS; fl.C_CloseSession = closeS;
    fl.C_Login = login; fl.C_Logout = logout; fl.C_GetAttributeValue = getAttr;
    fl.C_FindObjectsInit = findInit; fl.C_FindObjects = find; fl.C_FindObjectsFinal = findFin;
    fl.C_SignInit = signInit; fl.C_Sign = sign; fl.C_DecryptInit = decInit; fl.C_Decrypt = dec;
    *p = &fl;
    return OK;
}
