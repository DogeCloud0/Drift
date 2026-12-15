package app.drift.mockgps;
public class RouteTest {
 public static void main(String[] args){
  Route p=new Route(new double[][]{{25,121}});
  assert p.total==0&&p.at(30)[1]==121;
  Route r=new Route(new double[][]{{0,0},{0,0},{0,1},{0,2}});
  assert Math.abs(r.total-222390)<2;
  assert Math.abs(r.at(5/3.6*3600)[1]-0.044966)<0.00001;
  assert r.at(r.total+1)[1]==2;
  Route wrap=new Route(new double[][]{{0,179},{0,-179}});
  assert Math.abs(wrap.at(wrap.total/2)[1])==180;
  try{new Route(new double[][]{{91,0}});throw new AssertionError();}catch(IllegalArgumentException ok){}
  System.out.println("Route checks passed");
 }
}
