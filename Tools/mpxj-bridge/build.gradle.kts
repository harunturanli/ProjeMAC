plugins {
    java
    application
}

repositories {
    mavenCentral()
}

dependencies {
    implementation("net.sf.mpxj:mpxj:13.2.0")
}

application {
    mainClass.set("MpxjBridge")
}
