#ifndef DOORS_WINDOWS_H
#define DOORS_WINDOWS_H

typedef unsigned int DWORD;
typedef int BOOL;
typedef long long HANDLE;

#define WINAPI
#define TRUE 1
#define FALSE 0
#define NULL 0

#define ERROR_SUCCESS 0U
#define ERROR_FILE_NOT_FOUND 2U
#define ERROR_PATH_NOT_FOUND 3U
#define ERROR_ACCESS_DENIED 5U
#define ERROR_INVALID_HANDLE 6U
#define ERROR_SHARING_VIOLATION 32U
#define ERROR_INVALID_PARAMETER 87U
#define ERROR_DIR_NOT_EMPTY 145U
#define ERROR_DIRECTORY 267U
#define ERROR_FILE_EXISTS 80U
#define ERROR_ALREADY_EXISTS 183U

#define INVALID_FILE_ATTRIBUTES 0xFFFFFFFFU
#define FILE_ATTRIBUTE_ARCHIVE 0x20U
#define FILE_ATTRIBUTE_DIRECTORY 0x10U
#define FILE_ATTRIBUTE_NORMAL 0x80U
#define FILE_READ_DATA 1U
#define FILE_WRITE_DATA 2U
#define FILE_SHARE_READ 1U
#define FILE_SHARE_WRITE 2U
#define FILE_SHARE_DELETE 4U
#define OPEN_EXISTING 3U
#define CREATE_NEW 1U
#define CREATE_ALWAYS 2U
#define OPEN_ALWAYS 4U
#define TRUNCATE_EXISTING 5U
#define FILE_TYPE_DISK 1U
#define INVALID_HANDLE_VALUE ((HANDLE)-1)

DWORD GetFileAttributesA(char *lpFileName);
DWORD GetLastError(void);
void SetLastError(DWORD dwErrCode);
DWORD GetCurrentProcessId(void);
DWORD GetCurrentThreadId(void);
BOOL IsDebuggerPresent(void);
HANDLE CreateFileA(char *lpFileName, DWORD desiredAccess, DWORD shareMode,
                   void *securityAttributes, DWORD creationDisposition,
                   DWORD flagsAndAttributes, HANDLE templateFile);
BOOL CloseHandle(HANDLE hObject);
DWORD GetFileType(HANDLE hObject);
BOOL DeleteFileA(char *lpFileName);
BOOL CreateDirectoryA(char *lpPathName, void *lpSecurityAttributes);
BOOL RemoveDirectoryA(char *lpPathName);
BOOL MoveFileA(char *lpExistingFileName, char *lpNewFileName);
BOOL SetFileAttributesA(char *lpFileName, DWORD dwFileAttributes);

#endif
