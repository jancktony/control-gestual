package co.brisa.manos;

final class Motion {
    static final String[] names={"","↑  Arriba","↓  Abajo","←  Izquierda","→  Derecha"};
    private float x,y;
    private long start=-1,last=-1,until;
    private int count;
    float threshold=.15f;
    int feed(float a,float b,long now){
        if(now<until || a<0 || b<0){count=0;return 0;}
        if(count==0 || now-last>220 || now-start>700){
            x=a;y=b;start=last=now;count=1;return 0;
        }
        last=now;
        if(++count<3 || now-start<90)return 0;
        float dx=a-x,dy=b-y,h=Math.abs(dx),v=Math.abs(dy);
        if(Math.max(h,v)<threshold || Math.max(h,v)<1.45f*Math.min(h,v))return 0;
        until=now+900;count=0;
        return h>v?(dx<0?3:4):(dy<0?1:2);
    }
}
