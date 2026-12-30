# Leitura de ficha impressa (google_mlkit_text_recognition): o app usa só o
# alfabeto latino. O plugin referencia os reconhecedores de chinês,
# devanágari, japonês e coreano, que não entram no APK.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# O ML Kit cria estes registradores por reflexão, pelo construtor vazio. A
# regra que vem com a biblioteca preserva só a classe, e o R8 remove o
# construtor: no release o leitor não iniciava e nenhuma foto era lida.
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}
