import math
from datetime import datetime, timedelta, timezone
from xml.etree import ElementTree as ET

def coords(a,b):
    a,b = float(a),float(b)
    if not (-90 <= a <= 90 and -180 <= b <= 180):
        raise ValueError("Check latitude and longitude.")
    return a,b

def gpx(points,speed):
    if len(points)<2 or speed<=0:
        raise ValueError("Choose at least two stops and a positive speed.")
    root=ET.Element("gpx",version="1.1",creator="Drift",xmlns="http://www.topografix.com/GPX/1/1")
    seg=ET.SubElement(ET.SubElement(root,"trk"),"trkseg")
    start=datetime.now(timezone.utc).replace(microsecond=0)
    seconds=0
    def emit(a,b):
        p=ET.SubElement(seg,"trkpt",lat=str(a),lon=str(b))
        ET.SubElement(p,"time").text=(start+timedelta(seconds=seconds)).strftime("%Y-%m-%dT%H:%M:%SZ")
    emit(*coords(*points[0]))
    for (a,b),(x,y) in zip(points,points[1:]):
        coords(x,y)
        dx=(y-b+180)%360-180
        r=math.radians
        h=math.sin(r(x-a)/2)**2+math.cos(r(a))*math.cos(r(x))*math.sin(r(dx)/2)**2
        distance=12742000*math.asin(min(1,math.sqrt(h)))
        if distance<0.01: continue
        n=max(1,round(distance/speed))
        if n+seconds>21600: raise ValueError("Route exceeds six hours. Shorten it or increase speed.")
        for i in range(1,n+1):
            seconds+=1
            emit(a+(x-a)*i/n,(b+dx*i/n+180)%360-180)
    if not seconds: raise ValueError("Select two distinct stops.")
    return ET.tostring(root,encoding="utf-8",xml_declaration=True)
