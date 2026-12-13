package co.brisa.manos;
public class Check {
    public static void main(String[] args){
        int[][] moves={{0,-1},{0,1},{-1,0},{1,0},{1,1},{0,0}};
        for(int i=0;i<moves.length;i++){
            Motion m=new Motion();
            for(int j=0;j<3;j++){
                int d=m.feed(.5f+j*.1f*moves[i][0],.5f+j*.1f*moves[i][1],100*j);
                assert d==(j==2&&i<4?i+1:0);
            }
            if(i<4)for(int k=3;k<10;k++)assert m.feed(.2f*k,.3f,100*k)==0;
        }
        Motion m=new Motion();
        m.feed(0,0,0);m.feed(.1f,0,100);m.feed(-1,-1,150);assert m.feed(.4f,0,200)==0;
        Eco e=new Eco();int n=0;
        for(int t=0;t<60000;t++)if(e.due(t)){e.sample(t,false);n++;}
        assert n==120;
        e.sample(60000,true);assert !e.due(60082)&&e.due(60083);
        e.sample(60500,false);assert !e.due(60999)&&e.due(61000);
        float[][] boxes=new float[2016][18],scores=new float[2016][1];
        assert Anchors.decode(boxes,scores)[0]==-1;
        scores[1152][0]=2;assert Math.abs(Anchors.decode(boxes,scores)[1]-1f/24)<.001;
        System.out.println("OK");
    }
}
