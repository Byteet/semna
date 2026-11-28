#include "cpkcs11.h"
#include <PCSC/winscard.h>
#include <PCSC/wintypes.h>
#include <string.h>

// Writes the PC/SC reader list (NUL separated) to out. Returns bytes written, 0 when there are no readers.
unsigned long semna_list_readers(char *out, unsigned long capacity) {
    SCARDCONTEXT context = 0;
    if (SCardEstablishContext(SCARD_SCOPE_SYSTEM, NULL, NULL, &context) != SCARD_S_SUCCESS) return 0;
    uint32_t length = (uint32_t)capacity;
    LONG rv = SCardListReaders(context, NULL, out, &length);
    SCardReleaseContext(context);
    return rv == SCARD_S_SUCCESS ? length : 0;
}
