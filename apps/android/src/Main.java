package app.drift.mockgps;
import android.app.*;
import android.os.*;
import android.webkit.*;
import android.content.*;
import android.provider.Settings;
import android.location.*;
import org.json.*;
import java.util.*;
public class Main extends Activity {
 WebView web;
 Handler h=new Handler(Looper.getMainLooper());
 String last="";
 Runnable poll=new Runnable(){public void run(){
  String s=Drive.message;
  if(!s.equals(last)){last=s;web.evaluateJavascript("window.report && report("+JSONObject.quote(s)+")",null);}
  h.postDelayed(this,600);
 }};
 protected void onCreate(Bundle b){
  super.onCreate(b);
  web=new WebView(this);
  web.setBackgroundColor(0xff101520);
  web.setOnApplyWindowInsetsListener((v,i)->{v.setPadding(i.getSystemWindowInsetLeft(),i.getSystemWindowInsetTop(),i.getSystemWindowInsetRight(),i.getSystemWindowInsetBottom());return i;});
  setContentView(web);
  WebSettings w=web.getSettings();w.setJavaScriptEnabled(true);w.setDomStorageEnabled(true);
  w.setAllowFileAccess(false);w.setAllowContentAccess(false);w.setGeolocationEnabled(false);
  w.setUserAgentString(w.getUserAgentString()+" DriftMockGPS/1.0 (app.drift.mockgps)");
  web.setWebViewClient(new WebViewClient(){
   public boolean shouldOverrideUrlLoading(WebView v,WebResourceRequest r){return true;}
   public WebResourceResponse shouldInterceptRequest(WebView v,WebResourceRequest r){
    String url=r.getUrl().toString();
    if(url.startsWith("https://tile.openstreetmap.org/"))return null;
    if(url.startsWith("https://drift.invalid/")){
     String f=r.getUrl().getLastPathSegment();
     if(Arrays.asList("index.html","leaflet.css","leaflet.js").contains(f))try{
      return new WebResourceResponse(f.endsWith("html")?"text/html":f.endsWith("js")?"application/javascript":"text/css","UTF-8",getAssets().open(f));
     }catch(Exception ignored){}
    }
    return new WebResourceResponse("text/plain","UTF-8",new java.io.ByteArrayInputStream(new byte[0]));
   }
  });
  web.addJavascriptInterface(new Controls(),"Android");
  web.loadUrl("https://drift.invalid/index.html");
 }
 protected void onResume(){super.onResume();h.post(poll);}
 protected void onPause(){h.removeCallbacks(poll);super.onPause();}
 protected void onDestroy(){web.destroy();super.onDestroy();}
 class Controls {
  @JavascriptInterface public String state(){return Drive.message;}
  @JavascriptInterface public void settings(){runOnUiThread(()->{
   try{startActivity(new Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS));}
   catch(Exception e){startActivity(new Intent(Settings.ACTION_SETTINGS));}
  });}
  @JavascriptInterface public void stop(){runOnUiThread(()->stopService(new Intent(Main.this,Drive.class)));}
  @JavascriptInterface public void start(String path,double speed){runOnUiThread(()->{
   if(path.length()>30000||!(speed>=1&&speed<=160))return;
   if(getSystemService(AppOpsManager.class).checkOpNoThrow("android:mock_location",android.os.Process.myUid(),getPackageName())!=AppOpsManager.MODE_ALLOWED){
    Drive.message="Select Drift under Developer options → Select mock location app.";return;
   }
   if(checkSelfPermission("android.permission.ACCESS_COARSE_LOCATION")!=0){
    requestPermissions(new String[]{"android.permission.ACCESS_COARSE_LOCATION","android.permission.ACCESS_FINE_LOCATION"},1);
    Drive.message="Allow location while using Drift, then press Start again.";return;
   }
   if(!getSystemService(LocationManager.class).isProviderEnabled("gps")&&!Drive.active){
    Drive.message="Turn on Location in Android settings.";return;
   }
   try{startForegroundService(new Intent(Main.this,Drive.class).putExtra("path",path).putExtra("speed",speed));}
   catch(Exception e){Drive.message="Keep Drift open and check location permissions.";}
  });}
  @JavascriptInterface public void notifyMe(){runOnUiThread(()->{if(Build.VERSION.SDK_INT>=33)requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"},2);});}
 }
}
