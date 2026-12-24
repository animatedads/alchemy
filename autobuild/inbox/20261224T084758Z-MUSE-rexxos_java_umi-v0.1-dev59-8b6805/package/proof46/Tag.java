import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/* dev46 proof annotation: field + parameter targets, enum element.
   Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3). */
@Retention(RetentionPolicy.RUNTIME)
@Target({ElementType.FIELD, ElementType.PARAMETER, ElementType.METHOD})
public @interface Tag {
    String value() default "";
    Level level() default Level.LOW;
    int n() default 0;
}
