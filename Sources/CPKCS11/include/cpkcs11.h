// Minimal PKCS#11 (Cryptoki 2.x) declarations, written from the public OASIS specification.
#ifndef CPKCS11_H
#define CPKCS11_H

typedef unsigned char CK_BYTE;
typedef unsigned char CK_BBOOL;
typedef unsigned long CK_ULONG;
typedef CK_ULONG CK_RV;
typedef CK_ULONG CK_FLAGS;
typedef CK_ULONG CK_SLOT_ID;
typedef CK_ULONG CK_SESSION_HANDLE;
typedef CK_ULONG CK_OBJECT_HANDLE;
typedef CK_ULONG CK_ATTRIBUTE_TYPE;
typedef CK_ULONG CK_MECHANISM_TYPE;
typedef CK_ULONG CK_USER_TYPE;

typedef struct { CK_BYTE major; CK_BYTE minor; } CK_VERSION;

typedef struct {
    CK_VERSION cryptokiVersion;
    CK_BYTE manufacturerID[32];
    CK_FLAGS flags;
    CK_BYTE libraryDescription[32];
    CK_VERSION libraryVersion;
} CK_INFO;

typedef struct {
    CK_BYTE slotDescription[64];
    CK_BYTE manufacturerID[32];
    CK_FLAGS flags;
    CK_VERSION hardwareVersion;
    CK_VERSION firmwareVersion;
} CK_SLOT_INFO;

typedef struct {
    CK_BYTE label[32];
    CK_BYTE manufacturerID[32];
    CK_BYTE model[16];
    CK_BYTE serialNumber[16];
    CK_FLAGS flags;
    CK_ULONG ulMaxSessionCount;
    CK_ULONG ulSessionCount;
    CK_ULONG ulMaxRwSessionCount;
    CK_ULONG ulRwSessionCount;
    CK_ULONG ulMaxPinLen;
    CK_ULONG ulMinPinLen;
    CK_ULONG ulTotalPublicMemory;
    CK_ULONG ulFreePublicMemory;
    CK_ULONG ulTotalPrivateMemory;
    CK_ULONG ulFreePrivateMemory;
    CK_VERSION hardwareVersion;
    CK_VERSION firmwareVersion;
    CK_BYTE utcTime[16];
} CK_TOKEN_INFO;

typedef struct {
    CK_ATTRIBUTE_TYPE type;
    void *pValue;
    CK_ULONG ulValueLen;
} CK_ATTRIBUTE;

typedef struct {
    CK_MECHANISM_TYPE mechanism;
    void *pParameter;
    CK_ULONG ulParameterLen;
} CK_MECHANISM;

typedef struct {
    CK_MECHANISM_TYPE hashAlg;
    CK_ULONG mgf;
    CK_ULONG sLen;
} CK_RSA_PKCS_PSS_PARAMS;

typedef void *P11_UNUSED_FN;

typedef struct CK_FUNCTION_LIST CK_FUNCTION_LIST;

struct CK_FUNCTION_LIST {
    CK_VERSION version;
    CK_RV (*C_Initialize)(void *);
    CK_RV (*C_Finalize)(void *);
    CK_RV (*C_GetInfo)(CK_INFO *);
    CK_RV (*C_GetFunctionList)(CK_FUNCTION_LIST **);
    CK_RV (*C_GetSlotList)(CK_BBOOL, CK_SLOT_ID *, CK_ULONG *);
    CK_RV (*C_GetSlotInfo)(CK_SLOT_ID, CK_SLOT_INFO *);
    CK_RV (*C_GetTokenInfo)(CK_SLOT_ID, CK_TOKEN_INFO *);
    CK_RV (*C_GetMechanismList)(CK_SLOT_ID, CK_MECHANISM_TYPE *, CK_ULONG *);
    P11_UNUSED_FN C_GetMechanismInfo;
    P11_UNUSED_FN C_InitToken;
    CK_RV (*C_InitPIN)(CK_SESSION_HANDLE, CK_BYTE *, CK_ULONG);
    CK_RV (*C_SetPIN)(CK_SESSION_HANDLE, CK_BYTE *, CK_ULONG, CK_BYTE *, CK_ULONG);
    CK_RV (*C_OpenSession)(CK_SLOT_ID, CK_FLAGS, void *, void *, CK_SESSION_HANDLE *);
    CK_RV (*C_CloseSession)(CK_SESSION_HANDLE);
    P11_UNUSED_FN C_CloseAllSessions;
    P11_UNUSED_FN C_GetSessionInfo;
    P11_UNUSED_FN C_GetOperationState;
    P11_UNUSED_FN C_SetOperationState;
    CK_RV (*C_Login)(CK_SESSION_HANDLE, CK_USER_TYPE, CK_BYTE *, CK_ULONG);
    CK_RV (*C_Logout)(CK_SESSION_HANDLE);
    P11_UNUSED_FN C_CreateObject;
    P11_UNUSED_FN C_CopyObject;
    P11_UNUSED_FN C_DestroyObject;
    P11_UNUSED_FN C_GetObjectSize;
    CK_RV (*C_GetAttributeValue)(CK_SESSION_HANDLE, CK_OBJECT_HANDLE, CK_ATTRIBUTE *, CK_ULONG);
    P11_UNUSED_FN C_SetAttributeValue;
    CK_RV (*C_FindObjectsInit)(CK_SESSION_HANDLE, CK_ATTRIBUTE *, CK_ULONG);
    CK_RV (*C_FindObjects)(CK_SESSION_HANDLE, CK_OBJECT_HANDLE *, CK_ULONG, CK_ULONG *);
    CK_RV (*C_FindObjectsFinal)(CK_SESSION_HANDLE);
    P11_UNUSED_FN C_EncryptInit;
    P11_UNUSED_FN C_Encrypt;
    P11_UNUSED_FN C_EncryptUpdate;
    P11_UNUSED_FN C_EncryptFinal;
    CK_RV (*C_DecryptInit)(CK_SESSION_HANDLE, CK_MECHANISM *, CK_OBJECT_HANDLE);
    CK_RV (*C_Decrypt)(CK_SESSION_HANDLE, CK_BYTE *, CK_ULONG, CK_BYTE *, CK_ULONG *);
    P11_UNUSED_FN C_DecryptUpdate;
    P11_UNUSED_FN C_DecryptFinal;
    P11_UNUSED_FN C_DigestInit;
    P11_UNUSED_FN C_Digest;
    P11_UNUSED_FN C_DigestUpdate;
    P11_UNUSED_FN C_DigestKey;
    P11_UNUSED_FN C_DigestFinal;
    CK_RV (*C_SignInit)(CK_SESSION_HANDLE, CK_MECHANISM *, CK_OBJECT_HANDLE);
    CK_RV (*C_Sign)(CK_SESSION_HANDLE, CK_BYTE *, CK_ULONG, CK_BYTE *, CK_ULONG *);
    P11_UNUSED_FN C_SignUpdate;
    P11_UNUSED_FN C_SignFinal;
    P11_UNUSED_FN C_SignRecoverInit;
    P11_UNUSED_FN C_SignRecover;
    P11_UNUSED_FN C_VerifyInit;
    P11_UNUSED_FN C_Verify;
    P11_UNUSED_FN C_VerifyUpdate;
    P11_UNUSED_FN C_VerifyFinal;
    P11_UNUSED_FN C_VerifyRecoverInit;
    P11_UNUSED_FN C_VerifyRecover;
    P11_UNUSED_FN C_DigestEncryptUpdate;
    P11_UNUSED_FN C_DecryptDigestUpdate;
    P11_UNUSED_FN C_SignEncryptUpdate;
    P11_UNUSED_FN C_DecryptVerifyUpdate;
    P11_UNUSED_FN C_GenerateKey;
    P11_UNUSED_FN C_GenerateKeyPair;
    P11_UNUSED_FN C_WrapKey;
    P11_UNUSED_FN C_UnwrapKey;
    P11_UNUSED_FN C_DeriveKey;
    P11_UNUSED_FN C_SeedRandom;
    P11_UNUSED_FN C_GenerateRandom;
    P11_UNUSED_FN C_GetFunctionStatus;
    P11_UNUSED_FN C_CancelFunction;
    P11_UNUSED_FN C_WaitForSlotEvent;
};

typedef CK_RV (*CK_C_GetFunctionList)(CK_FUNCTION_LIST **);

unsigned long semna_list_readers(char *out, unsigned long capacity);

#endif
