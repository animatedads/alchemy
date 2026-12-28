package org.netrexx.umi;
/* dev61: parent service error (status 2) or guest-side bound /
   protocol refusal (negative code). Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). */
public class UmiServiceException extends RuntimeException {
  private final int code;
  public UmiServiceException(int code, String message) {
    super(message); this.code = code;
  }
  public int getCode() { return code; }
}
