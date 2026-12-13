package co.brisa.manos;
final class Eco {
    private long next,fastUntil;
    boolean due(long now){return now>=next;}
    void sample(long now,boolean present){
        if(present)fastUntil=now+450;
        next=now+(now<fastUntil?83:500);
    }
}
