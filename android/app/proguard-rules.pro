# Keep TNoodle-lib and its puzzle/solver classes intact under R8 shrinking.
-keep class org.worldcubeassociation.tnoodle.** { *; }
-keep class * extends org.worldcubeassociation.tnoodle.scrambles.Puzzle { *; }
-keep class cs.min2phase.** { *; }
-keepclassmembers class * extends java.lang.Enum {
    <fields>;
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
-keepattributes *Annotation*,InnerClasses,Signature,EnclosingMethod
