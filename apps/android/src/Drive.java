package app.drift.mockgps;
import android.app.*;
import android.content.*;
import android.os.*;
import android.location.*;
import org.json.*;
public class Drive extends Service implements Runnable {
 static volatile String message="Ready • No simulation";
 static volatile boolean active=false;
 Handler handler=new Handler(Looper.getMainLooper());
 LocationManager lm;
 Route route;
 double speed;
 long start;
 boolean owned=false,failed=false;
 public IBinder onBind(Intent i){return null;}
 public int onStartCommand(Intent i,int flags,int id){
  if(i==null||"stop".equals(i.getAction())){stopSelf();return START_NOT_STICKY;}
  handler.removeCallbacks(this);
  try{
   NotificationManager nm=getSystemService(NotificationManager.class);
   nm.createNotificationChannel(new NotificationChannel("drive","Simulation",NotificationManager.IMPORTANCE_LOW));
   PendingIntent stop=PendingIntent.getService(this,1,new Intent(this,Drive.class).setAction("stop"),PendingIntent.FLAG_IMMUTABLE);
   startForeground(7,new Notification.Builder(this,"drive").setSmallIcon(android.R.drawable.ic_menu_mylocation)
    .setContentTitle("Drift • Simulating GPS").setContentText("Tap to return to the map")
    .setContentIntent(PendingIntent.getActivity(this,0,new Intent(this,Main.class),PendingIntent.FLAG_IMMUTABLE))
    .addAction(android.R.drawable.ic_delete,"Restore GPS",stop).setOngoing(true).build());
   JSONArray arr=new JSONArray(i.getStringExtra("path"));
   double[][] p=new double[arr.length()][2];
   for(int k=0;k<p.length;k++)for(int j=0;j<2;j++)p[k][j]=arr.getJSONArray(k).getDouble(j);
   route=new Route(p);speed=i.getDoubleExtra("speed",5)/3.6;
   lm=getSystemService(LocationManager.class);
   if(!owned){
    lm.addTestProvider("gps",false,true,false,false,true,true,true,3,1);
    owned=true;
    lm.setTestProviderEnabled("gps",true);
   }
   start=SystemClock.elapsedRealtime();run();
  }catch(Exception e){fail();}
  return START_NOT_STICKY;
 }
 public void run(){
  try{
   double m=(SystemClock.elapsedRealtime()-start)*speed/1000;
   double[] xy=route.at(m);
   Location l=new Location("gps");l.setLatitude(xy[0]);l.setLongitude(xy[1]);
   l.setAccuracy(4);l.setSpeed(m<route.total?(float)speed:0);
   l.setTime(System.currentTimeMillis());l.setElapsedRealtimeNanos(SystemClock.elapsedRealtimeNanos());
   lm.setTestProviderLocation("gps",l);
   active=true;message=route.total==0?"Active • Holding pin":m>=route.total?"Active • Holding destination":"Active • Route "+(int)(100*m/route.total)+"%";
   handler.postDelayed(this,1000);
  }catch(Exception e){fail();}
 }
 void fail(){failed=true;message="Simulation failed. Check mock app selection and permissions.";stopSelf();}
 public void onDestroy(){
  handler.removeCallbacks(this);
  active=false;
  if(!failed)message="Stopped • GPS simulation off";
  if(owned)try{lm.removeTestProvider("gps");}catch(Exception e){message="Check Developer options and clear the mock app selection.";}
  stopForeground(true);super.onDestroy();
 }
}
