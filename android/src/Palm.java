package co.brisa.manos;
import android.content.Context;
import java.io.*;
import java.nio.*;
import java.util.*;
import org.tensorflow.lite.Interpreter;

final class Palm {
    private final Interpreter net;
    private final ByteBuffer input=ByteBuffer.allocateDirect(192*192*12).order(ByteOrder.nativeOrder());
    private final float[][][] boxes=new float[1][2016][18],scores=new float[1][2016][1];
    private final Map<Integer,Object> outputs=new HashMap<>();
    Palm(Context context)throws IOException{
        ByteBuffer model=ByteBuffer.allocateDirect(2339878).order(ByteOrder.nativeOrder());
        try(InputStream stream=context.getAssets().open("hand_detector.tflite")){
            byte[] block=new byte[8192];int n;
            while((n=stream.read(block))!=-1)model.put(block,0,n);
        }
        model.rewind();
        net=new Interpreter(model,new Interpreter.Options().setNumThreads(2));
        outputs.put(0,boxes);outputs.put(1,scores);
    }
    void close(){net.close();}
    private static float channel(int v){return Math.min(255,Math.max(0,v>>8))/255f;}
    // Sample a square, upright, mirrored image directly from the front camera's NV21 buffer.
    float[] locate(byte[] data,int w,int h,int angle){
        int side=Math.max(w,h);
        input.rewind();
        for(int row=0;row<192;row++)for(int col=0;col<192;col++){
            int a=side-1-col*side/192,b=row*side/192;
            int x=(angle==90?b:angle==180?side-1-a:angle==270?side-1-b:a)-(side-w)/2;
            int y=(angle==90?side-1-a:angle==180?side-1-b:angle==270?a:b)-(side-h)/2;
            if(x<0||y<0||x>=w||y>=h){input.putFloat(0).putFloat(0).putFloat(0);continue;}
            int k=w*h+(y/2)*w+(x&~1);
            int l=298*((data[y*w+x]&255)-16)+128,v=(data[k]&255)-128,u=(data[k+1]&255)-128;
            input.putFloat(channel(l+409*v)).putFloat(channel(l-100*u-208*v)).putFloat(channel(l+516*u));
        }
        input.rewind();
        net.runForMultipleInputsOutputs(new Object[]{input},outputs);
        return Anchors.decode(boxes[0],scores[0]);
    }
}
