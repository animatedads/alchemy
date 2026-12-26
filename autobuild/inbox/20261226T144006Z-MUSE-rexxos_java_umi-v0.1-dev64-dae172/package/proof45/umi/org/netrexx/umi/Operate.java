package org.netrexx.umi;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * Opt-in marker for a grid operation method (dev45).
 *
 * Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
 *
 * If any method declared in the host class carries @Operate,
 * GridUmiJsonWorker admits only @Operate methods; an unannotated
 * public static helper is rejected. A host class with no @Operate
 * at all keeps the dev44 rule (public static declared = admitted),
 * so existing operation classes run unchanged. The value is free
 * text for the operator; the worker does not interpret it.
 *
 * Package org.netrexx.umi is provisional: org.rexxla would need
 * RexxLA's permission. No namespace is claimed.
 */
@Retention(RetentionPolicy.RUNTIME)
@Target(ElementType.METHOD)
public @interface Operate {
    String value() default "";
}
