plugins {
    java
    application
}

repositories {
    mavenCentral()
}

dependencies {
    // Older than 16.5.0 has known vulnerabilities in reading files
    implementation("org.mpxj:mpxj:16.12.2")
}

application {
    mainClass.set("MpxjBridge")
}
