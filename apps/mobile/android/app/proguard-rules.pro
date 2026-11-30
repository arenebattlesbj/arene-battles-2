# ML Kit retrouve ses composants par réflexion au démarrage (MlKitInitProvider) : R8 ne doit pas
# retirer ces classes ni leurs constructeurs, sinon le détourage échoue sur chaque image.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_** { *; }
