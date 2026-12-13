package co.brisa.manos;
import android.app.*;
import android.content.*;
import android.os.*;
import android.graphics.*;
import android.hardware.Camera;
import android.view.WindowManager;
import java.util.*;

public class Tracker extends Service {
    static Tracker live;
    private final Handler ui=new Handler(Looper.getMainLooper());
    private HandlerThread thread;
    private Handler worker;
    private Camera camera;
    private SurfaceTexture surface;
    private Palm palm;
    private boolean practice,allowed,ended;
    private volatile int generation;
    private Set<String> selected;
    private final Runnable expire=this::finishSession;
    private final Runnable conceal=()->{if(Swipe.active!=null)Swipe.active.hide();Main.status("Buscando tu mano");};
    private final BroadcastReceiver screen=new BroadcastReceiver(){
        public void onReceive(Context c,Intent i){finishSession();}
    };
    public IBinder onBind(Intent i){return null;}
    public void onCreate(){
        thread=new HandlerThread("Brisa");thread.start();worker=new Handler(thread.getLooper());
        registerReceiver(screen,new IntentFilter(Intent.ACTION_SCREEN_OFF));
    }
    private PendingIntent open(){
        return PendingIntent.getActivity(this,1,new Intent(this,Main.class),PendingIntent.FLAG_IMMUTABLE);
    }
    private void notifyState(String text){
        NotificationManager nm=getSystemService(NotificationManager.class);
        nm.createNotificationChannel(new NotificationChannel("eco","Sesión",NotificationManager.IMPORTANCE_LOW));
        PendingIntent stop=PendingIntent.getService(this,0,new Intent(this,Tracker.class).setAction("stop"),PendingIntent.FLAG_IMMUTABLE);
        startForeground(12,new Notification.Builder(this,"eco").setSmallIcon(R.drawable.icon)
            .setContentTitle("Brisa").setContentText(text).setOngoing(true).setContentIntent(open())
            .addAction(new Notification.Action.Builder(null,"Detener",stop).build()).build());
    }
    public int onStartCommand(Intent intent,int flags,int id){
        if(intent==null||"stop".equals(intent.getAction())){finishSession();return START_NOT_STICKY;}
        if(live!=null||ended)return START_NOT_STICKY;
        practice=intent.getBooleanExtra("practice",true);
        selected=new HashSet<>(getSharedPreferences("config",0).getStringSet("apps",Collections.emptySet()));
        live=this;
        try{notifyState("Preparando sesión");}catch(RuntimeException e){finishSession();return START_NOT_STICKY;}
        renew();
        if(practice)app(getPackageName());
        else{notifyState("En espera · Cámara apagada");Main.status("Abre una de las apps elegidas");}
        return START_NOT_STICKY;
    }
    void renew(){ui.removeCallbacks(expire);ui.postDelayed(expire,120000);}
    void app(String pkg){
        if(ended)return;
        boolean ok=practice?pkg.equals(getPackageName()):Swipe.active!=null&&selected.contains(pkg);
        if(ok==allowed)return;
        allowed=ok;int token=++generation;
        ui.removeCallbacks(conceal);conceal.run();
        if(!ok){
            worker.post(this::release);
            Main.status("En espera · Cámara apagada");notifyState("En espera · Cámara apagada");return;
        }
        notifyState(practice?"Práctica · Cámara activa":"Cámara activa · Control por gestos");
        worker.post(()->startCamera(token));
    }
    private void startCamera(int token){
        if(token!=generation)return;
        try{
            Camera.CameraInfo info=new Camera.CameraInfo();int id=0;
            for(;id<Camera.getNumberOfCameras();id++){
                Camera.getCameraInfo(id,info);if(info.facing==Camera.CameraInfo.CAMERA_FACING_FRONT)break;
            }
            palm=new Palm(this);
            camera=Camera.open(id);
            Camera.Parameters params=camera.getParameters();
            Camera.Size size=Collections.min(params.getSupportedPreviewSizes(),Comparator.comparingInt(s->Math.abs(s.width-320)+Math.abs(s.height-240)));
            params.setPreviewSize(size.width,size.height);params.setPreviewFormat(ImageFormat.NV21);
            int[] range=Collections.min(params.getSupportedPreviewFpsRange(),Comparator.comparingInt(r->Math.abs(r[1]-15000)+r[0]/5));
            params.setPreviewFpsRange(range[0],range[1]);camera.setParameters(params);
            surface=new SurfaceTexture(false);camera.setPreviewTexture(surface);
            camera.setErrorCallback((error,c)->failure(token));
            Eco eco=new Eco();Motion motion=new Motion();
            motion.threshold=getSharedPreferences("config",0).getInt("distance",15)/100f;
            camera.addCallbackBuffer(new byte[size.width*size.height*3/2]);
            camera.setPreviewCallbackWithBuffer((bytes,c)->{
                if(token!=generation||c!=camera)return;
                try{
                    long now=SystemClock.elapsedRealtime();
                    if(eco.due(now)){
                        int rotation=getSystemService(WindowManager.class).getDefaultDisplay().getRotation()*90;
                        float[] pos=palm.locate(bytes,size.width,size.height,(info.orientation+rotation)%360);
                        boolean found=pos[0]>=0&&pos[1]>=0;
                        eco.sample(now,found);
                        int dir=motion.feed(pos[0],pos[1],now);
                        if(found)ui.post(()->detected(token,dir));
                    }
                    c.addCallbackBuffer(bytes);
                }catch(RuntimeException e){failure(token);}
            });
            camera.startPreview();
        }catch(Exception|LinkageError e){failure(token);}
    }
    private void failure(int token){
        ui.post(()->{if(generation==token){finishSession();android.widget.Toast.makeText(this,"No se pudo iniciar la cámara o el detector",1).show();}});
    }
    private void detected(int token,int dir){
        if(token!=generation||ended||!allowed)return;
        ui.removeCallbacks(conceal);ui.postDelayed(conceal,400);
        if(!practice&&Swipe.active!=null)Swipe.active.show();
        if(dir==0){Main.status("✋  Mano detectada");return;}
        renew();
        if(practice)Main.gesture(Motion.names[dir]);
        else if(Swipe.active!=null)Swipe.active.send(dir);
    }
    private void release(){
        if(camera!=null){camera.release();camera=null;}
        if(surface!=null){surface.release();surface=null;}
        if(palm!=null){palm.close();palm=null;}
    }
    void finishSession(){
        if(ended)return;
        ended=true;generation++;live=null;ui.removeCallbacksAndMessages(null);
        if(Swipe.active!=null)Swipe.active.hide();
        worker.post(this::release);stopForeground(true);stopSelf();Main.status("Cámara apagada");
    }
    public void onDestroy(){
        finishSession();unregisterReceiver(screen);thread.quitSafely();super.onDestroy();
    }
    static void leavePractice(){if(live!=null&&live.practice)live.finishSession();}
}
