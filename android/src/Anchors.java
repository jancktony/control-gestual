package co.brisa.manos;
final class Anchors {
    // MediaPipe palm detector has 2 anchors per 8px cell and 6 per 16px cell.
    static float[] decode(float[][] boxes,float[][] scores){
        int best=-1;float logit=.85f;
        for(int i=0;i<scores.length;i++)if(scores[i][0]>logit){best=i;logit=scores[i][0];}
        if(best<0)return new float[]{-1,-1};
        int grid=best<1152?24:12,cell=grid==24?best/2:(best-1152)/6;
        return new float[]{(cell%grid+.5f)/grid+boxes[best][0]/192,
                           (cell/grid+.5f)/grid+boxes[best][1]/192};
    }
}
