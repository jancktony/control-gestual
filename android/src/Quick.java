package co.brisa.manos;
import android.service.quicksettings.*;
import android.content.Intent;
import android.app.PendingIntent;
public class Quick extends TileService {
    public void onStartListening(){
        Tile t=getQsTile();
        if(t!=null){t.setState(Tracker.live==null?Tile.STATE_INACTIVE:Tile.STATE_ACTIVE);t.updateTile();}
    }
    public void onClick(){
        if(Tracker.live!=null){Tracker.live.finishSession();onStartListening();return;}
        Intent i=new Intent(this,Main.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        if(android.os.Build.VERSION.SDK_INT>=34)
            startActivityAndCollapse(PendingIntent.getActivity(this,2,i,PendingIntent.FLAG_IMMUTABLE));
        else startActivityAndCollapse(i);
    }
}
