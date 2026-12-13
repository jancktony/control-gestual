package co.brisa.manos;
import android.accessibilityservice.*;
import android.graphics.*;
import android.view.*;
import android.view.accessibility.AccessibilityEvent;

public class Swipe extends AccessibilityService {
    static Swipe active;
    protected void onServiceConnected(){active=this;}
    public void onDestroy(){hide();if(active==this){active=null;if(Tracker.live!=null)Tracker.live.app("");}super.onDestroy();}
    private View icon;
    public void onAccessibilityEvent(AccessibilityEvent e){
        if(Tracker.live!=null && e.getEventType()==AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED)
            Tracker.live.app(String.valueOf(e.getPackageName()));
    }
    void hide(){
        if(icon!=null){
            try{getSystemService(WindowManager.class).removeView(icon);}catch(RuntimeException ignored){}
            icon=null;
        }
    }
    void show(){
        if(icon!=null)return;
        int d=Math.round(getResources().getDisplayMetrics().density*32);
        WindowManager.LayoutParams p=new WindowManager.LayoutParams(d,d,WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE|WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE,
            PixelFormat.TRANSLUCENT);
        p.gravity=Gravity.RIGHT|Gravity.CENTER_VERTICAL;p.x=d/3;
        View v=new View(this);v.setBackgroundResource(R.drawable.hand);v.setAlpha(.76f);
        try{getSystemService(WindowManager.class).addView(v,p);icon=v;}catch(RuntimeException ignored){}
    }
    public void onInterrupt(){}
    boolean send(int direction){
        Point p=new Point();
        getSystemService(WindowManager.class).getDefaultDisplay().getRealSize(p);
        float x=p.x*.5f,y=p.y*.5f;
        float dx=direction==3?-x*.55f:direction==4?x*.55f:0;
        float dy=direction==1?-y*.46f:direction==2?y*.46f:0;
        Path path=new Path();path.moveTo(x-dx,y-dy);path.lineTo(x+dx,y+dy);
        return dispatchGesture(new GestureDescription.Builder().addStroke(
            new GestureDescription.StrokeDescription(path,0,265)).build(),null,null);
    }
}
