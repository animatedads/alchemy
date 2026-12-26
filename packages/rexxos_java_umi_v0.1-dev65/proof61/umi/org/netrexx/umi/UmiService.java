package org.netrexx.umi;
/* dev61: message-slot service exchange matching the ooRexx uMI
   communications window. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). Native in the Java guest;
   this source is the API record shipped as a standard slot.
   Synchronous, one call outstanding. Framed request <=1 MiB,
   answer <=8 MiB. Without a handler granted to the run, call
   fast-refuses with IllegalStateException. A parent error
   (status 2) raises UmiServiceException with its code/message.
   Once published a call is uninterruptible; an interrupt during
   it leaves the thread's interrupt flag set on return. */
public final class UmiService {
  private UmiService() { }
  public static native byte[] call(String op, byte[] data);
  public static native String call(String op, String data);
}
