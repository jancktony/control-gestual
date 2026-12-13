package co.brisa.manos;
import android.app.*;
import android.os.*;
import android.content.*;
import android.content.pm.*;
import android.widget.*;
import android.view.*;
import android.graphics.drawable.GradientDrawable;
import android.provider.Settings;
import java.util.*;

public class Main extends Activity {
    static Main visible;
    private LinearLayout stack;
    private TextView state,apps;
    private Button run,test;
    private boolean practice;
    private long hold;
    private SharedPreferences prefs;
    private static final int mint=0xffa4f6cb,ink=0xff112825,white=0xfff1faf6,gray=0xffb1c7c2;
    int dp(int n){return Math.round(getResources().getDisplayMetrics().density*n);}
    GradientDrawable bg(int color){
        GradientDrawable g=new GradientDrawable();g.setColor(color);g.setCornerRadius(dp(22));return g;
    }
    <T extends TextView> T add(T v,String s,int size,int color){
        v.setText(s);v.setTextColor(color);v.setTextSize(size);v.setGravity(Gravity.CENTER);
        v.setPadding(dp(8),dp(10),dp(8),dp(10));
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,-2);p.topMargin=dp(6);stack.addView(v,p);return v;
    }
    Button button(String s,boolean primary,Runnable action){
        Button b=add(new Button(this),s,16,primary?ink:mint);b.setAllCaps(false);
        b.setBackground(bg(primary?mint:0xff1e3633));b.setMinHeight(dp(50));b.setOnClickListener(v->action.run());return b;
    }
    public void onCreate(Bundle saved){
        super.onCreate(saved);
        prefs=getSharedPreferences("config",0);
        ScrollView scroll=new ScrollView(this);scroll.setBackgroundColor(0xff0f1e1d);
        stack=new LinearLayout(this);stack.setOrientation(LinearLayout.VERTICAL);
        stack.setPadding(dp(20),dp(38),dp(20),dp(38));scroll.addView(stack);setContentView(scroll);
        add(new TextView(this),"Brisa",36,white);
        add(new TextView(this),"CONTROL POR GESTOS   •   ECO",12,mint);
        state=add(new TextView(this),"Cámara apagada",19,white);state.setMinHeight(dp(84));state.setBackground(bg(ink));
        run=button("Activar gestos",true,()->{if(Tracker.live!=null)Tracker.live.finishSession();else begin(false);});
        test=button("Practicar sin controlar otras apps",false,()->begin(true));
        add(new TextView(this),"Muestra la palma, espera la manito y mueve la mano hacia arriba, abajo o a un lado. Retírala antes de repetir.",15,gray);
        apps=button("Elegir aplicaciones",false,this::pick);
        button("Accesibilidad de Android",false,()->new AlertDialog.Builder(this)
            .setTitle("Brisa · Deslizar").setMessage("El servicio recibe el nombre de la app en pantalla para limitar el uso de la cámara y enviar deslizamientos a las apps elegidas. No lee su contenido. Actívalo en Accesibilidad solo si quieres controlar otras apps.")
            .setPositiveButton("Abrir ajustes",(d,w)->startActivity(new Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))).setNegativeButton("Cancelar",null).show());
        TextView label=add(new TextView(this),"",15,white);
        SeekBar bar=new SeekBar(this);bar.setMax(15);bar.setProgress(prefs.getInt("distance",15)-10);
        Runnable update=()->label.setText("Recorrido mínimo  ·  "+(10+bar.getProgress())+" %");
        update.run();bar.setContentDescription("Recorrido mínimo para la próxima sesión");bar.setMinimumHeight(dp(44));stack.addView(bar);
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            public void onProgressChanged(SeekBar b,int i,boolean user){update.run();prefs.edit().putInt("distance",10+i).apply();}
            public void onStartTrackingTouch(SeekBar b){}public void onStopTrackingTouch(SeekBar b){}
        });
        add(new TextView(this),"Los cambios se aplican en la próxima sesión. La cámara frontal procesa las imágenes en el teléfono sin guardarlas. La sesión termina al apagar la pantalla o tras 2 minutos sin gestos.",14,gray);
    }
    Set<String> selected(){return new HashSet<>(prefs.getStringSet("apps",Collections.emptySet()));}
    void pick(){
        if(Tracker.live!=null)Tracker.live.finishSession();
        PackageManager pm=getPackageManager();
        Map<String,String> map=new LinkedHashMap<>();
        for(ResolveInfo r:pm.queryIntentActivities(new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER),0)){
            String pkg=r.activityInfo.packageName;
            if(!pkg.equals(getPackageName()))map.put(pkg,r.loadLabel(pm).toString());
        }
        String[] keys=map.keySet().toArray(new String[0]);Arrays.sort(keys,Comparator.comparing(map::get));
        String[] names=new String[keys.length];boolean[] checked=new boolean[keys.length];Set<String> chosen=selected();
        for(int i=0;i<keys.length;i++){names[i]=map.get(keys[i]);checked[i]=chosen.contains(keys[i]);}
        new AlertDialog.Builder(this).setTitle("Permitir deslizamientos en")
            .setMultiChoiceItems(names,checked,(d,i,on)->{if(on)chosen.add(keys[i]);else chosen.remove(keys[i]);})
            .setPositiveButton("Guardar",(d,w)->{prefs.edit().putStringSet("apps",chosen).apply();refresh();})
            .setNegativeButton("Cancelar",null).show();
    }
    void begin(boolean demo){
        practice=demo;
        if(!demo&&selected().isEmpty()){pick();return;}
        if(!demo&&Swipe.active==null){state.setText("Activa Brisa en Accesibilidad");return;}
        ArrayList<String> missing=new ArrayList<>();
        if(checkSelfPermission(android.Manifest.permission.CAMERA)!=0)missing.add(android.Manifest.permission.CAMERA);
        if(Build.VERSION.SDK_INT>=33&&checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)!=0)missing.add(android.Manifest.permission.POST_NOTIFICATIONS);
        if(!missing.isEmpty()){requestPermissions(missing.toArray(new String[0]),4);return;}
        startForegroundService(new Intent(this,Tracker.class).putExtra("practice",demo));
    }
    public void onRequestPermissionsResult(int id,String[] permissions,int[] results){
        if(id!=4||results.length==0)return;
        for(int r:results)if(r!=0){state.setText("Habilita cámara y avisos para poder detener la sesión");return;}
        begin(practice);
    }
    void refresh(){
        run.setText(Tracker.live==null?"Activar gestos":"Detener sesión");test.setEnabled(Tracker.live==null);
        apps.setText("Elegir aplicaciones  ·  "+selected().size());
    }
    protected void onResume(){super.onResume();visible=this;refresh();if(Tracker.live==null)state.setText("Cámara apagada");else Tracker.live.app(getPackageName());}
    protected void onPause(){visible=null;Tracker.leavePractice();super.onPause();}
    static void status(String s){
        if(visible!=null){if(Tracker.live==null||SystemClock.uptimeMillis()>visible.hold)visible.state.setText(s);visible.refresh();}
    }
    static void gesture(String s){if(visible!=null){visible.hold=SystemClock.uptimeMillis()+800;visible.state.setText(s);}}
}
