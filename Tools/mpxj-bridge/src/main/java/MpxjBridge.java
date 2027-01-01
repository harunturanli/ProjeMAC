import org.mpxj.ProjectFile;
import org.mpxj.mpp.MPPReader;
import org.mpxj.mspdi.MSPDIWriter;

import java.io.File;

/**
 * Offline local sidecar CLI converting MS Project .mpp files into MSPDI XML on stdout.
 * Reads .mpp only: a reader for every format would also open archives and XML that somebody has prepared.
 * Build with Gradle / GraalVM Native Image and place binary at ProjeMAC.app/Contents/Helpers/mpxj-bridge.
 */
public class MpxjBridge {
    public static void main(String[] args) throws Exception {
        String inputPath = null;
        for (int i = 0; i < args.length - 1; i++) {
            if ("--input".equals(args[i])) {
                inputPath = args[i + 1];
            }
        }
        if (inputPath == null) {
            System.err.println("Usage: mpxj-bridge --input <file.mpp> [--format mspdi-xml]");
            System.exit(2);
        }
        MPPReader reader = new MPPReader();
        ProjectFile project = reader.read(new File(inputPath));
        MSPDIWriter writer = new MSPDIWriter();
        writer.write(project, System.out);
    }
}
