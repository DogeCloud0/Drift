package app.drift.mockgps;
final class Route {
 final double[][] points;
 final double[] distances;
 final double total;
 Route(double[][] p){
  if(p.length<1||p.length>500)throw new IllegalArgumentException();
  points=p;distances=new double[p.length];double sum=0;
  for(int i=0;i<p.length;i++){
   if(!(Math.abs(p[i][0])<=90&&Math.abs(p[i][1])<=180))throw new IllegalArgumentException();
   if(i==0)continue;
   double a=Math.toRadians(p[i-1][0]),b=Math.toRadians(p[i][0]);
   double x=Math.sin((b-a)/2),y=Math.sin(Math.toRadians(p[i][1]-p[i-1][1])/2);
   sum+=12742000*Math.asin(Math.sqrt(Math.min(1,x*x+Math.cos(a)*Math.cos(b)*y*y)));
   distances[i]=sum;
  }
  total=sum;
 }
 double[] at(double m){
  for(int i=1;i<points.length;i++)if(m<distances[i]){
   double t=(m-distances[i-1])/(distances[i]-distances[i-1]);
   double[] a=points[i-1],b=points[i];
   double dl=(b[1]-a[1]+540)%360-180;
   return new double[]{a[0]+t*(b[0]-a[0]),(a[1]+t*dl+540)%360-180};
  }
  return points[points.length-1];
 }
}
