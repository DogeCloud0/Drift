import subprocess, sys, tempfile, os
import tkinter as tk
from tkinter import ttk, messagebox
from pathlib import Path
from tkintermapview import TkinterMapView, convert_address_to_coordinates
from route import coords, gpx

root=tk.Tk()
root.title("Drift   /   iPhone location testing")
root.geometry("1100x750")
root.minsize(930,720)
bg="#101727"
mint="#60e4cb"
side=tk.Frame(root,bg=bg,padx=20,pady=12)
side.pack(side="left",fill="y")
view=TkinterMapView(root,corner_radius=0)
view.pack(fill="both",expand=True)
view.set_position(37.775,-122.42)
view.set_zoom(12)
tk.Label(view,text="© OpenStreetMap contributors • openstreetmap.org/copyright").place(relx=1,rely=1,anchor="se")
points=[]
proc=None
temp=None
active=False
kind=""
base=[sys.executable,"-m","pymobiledevice3"]
sim=["developer","dvt","simulate-location"]
mode=tk.StringVar(value="Single pin")
speed=tk.StringVar(value="Walk")
status=tk.StringVar(value="Connect one unlocked iPhone and tap Trust. Check USB before starting.")
info=tk.StringVar(value="Click the map to select a pin.")

def label(text,size=10,color="white"):
    tk.Label(side,text=text,bg=bg,fg=color,font=("Segoe UI",size,"bold")).pack(anchor="w",pady=4)
def button(text,fn,primary=False):
    tk.Button(side,text=text,command=fn,font=("Segoe UI",10,"bold"),bg=mint if primary else "#28334c",
              fg=bg if primary else "white",relief="flat",pady=6).pack(fill="x",pady=3)
def draw():
    view.delete_all_marker()
    view.delete_all_path()
    for i,p in enumerate(points): view.set_marker(*p,text=str(i+1))
    if len(points)>1: view.set_path(points,color="#6656ea",width=4)
    info.set(f"{len(points)} selected   •   {points[-1][0]:.5f}, {points[-1][1]:.5f}" if points else "Click the map to add a point.")
def add(p):
    if mode.get()=="Single pin": points.clear()
    points.append(coords(*p))
    draw()
def reset(*_):
    points.clear()
    draw()
def search(*_):
    try:
        s=entry.get().strip()
        if not s: return
        try: p=coords(*s.split(","))
        except (TypeError,ValueError):
            if s[0] in "-+0123456789" and "," in s and not any(c.isalpha() for c in s): raise ValueError("Invalid coordinates.")
            p=convert_address_to_coordinates(s)
            if not p or None in p: raise ValueError("Place not found. Try coordinates.")
        view.set_position(*p)
        view.set_zoom(15)
        add(p)
    except Exception as e: status.set(str(e))
def cleanup():
    global temp
    if temp: temp.cleanup()
    temp=None
def run(action):
    global proc,temp,active,kind,log
    if proc and action!="Restore":
        status.set("A command is running. Restore GPS to stop playback.")
        return
    try:
        if proc:
            if kind not in ("Route","Pin"): return
            proc.terminate()
            proc.wait(timeout=5)
            proc=None
            log.close()
            cleanup()
        if action=="USB": args=["usbmux","list"]
        elif action=="Prepare": args=["mounter","auto-mount"]
        elif action=="Restore": args=sim+["clear"]
        elif action=="Pin":
            if not points: raise ValueError("Select a pin first.")
            args=sim+["set","--",*(str(v) for v in points[-1])]
        else:
            data=gpx(points,{"Walk":1.4,"Cycle":5,"Drive":14}[speed.get()])
            temp=tempfile.TemporaryDirectory()
            path=Path(temp.name)/"route.gpx"
            path.write_bytes(data)
            args=sim+["play",str(path)]
        log=tempfile.TemporaryFile()
        proc=subprocess.Popen(base+args,stdin=subprocess.DEVNULL,stdout=log,stderr=subprocess.STDOUT)
        kind=action
        if action in ("Route","Pin"): active=True
        status.set(action+" command running. Check the iPhone for prompts or location changes.")
        root.after(300,poll,proc)
    except Exception as e:
        if not proc: cleanup()
        status.set(str(e))
def poll(child):
    global proc,active
    if child is not proc: return
    if child.poll() is None:
        root.after(300,poll,child)
        return
    proc=None
    log.seek(0)
    output=log.read().decode("utf-8","replace")
    log.close()
    cleanup()
    if child.returncode or kind=="USB":
        status.set("Command failed. See details." if child.returncode else "Confirm exactly one iPhone appears in the list.")
        messagebox.showinfo("Drift • "+kind,output[-1600:] or "No device output. Check USB drivers and Trust.")
    else:
        if kind=="Restore": active=False
        status.set(kind+" command completed. Verify the result on your phone.")
def close():
    if proc and kind not in ("Route","Pin"):
        return messagebox.showinfo("Drift","Wait for the device command to finish.")
    if active and not messagebox.askyesno("Exit Drift?","Simulation may remain active. Exit without restoring GPS?"): return
    if proc:
        proc.terminate()
        proc.wait()
    cleanup()
    root.destroy()

label("Drift",25,mint)
label("01    IPHONE  /  USB",10,"#a7bbdc")
button("Check USB",lambda:run("USB"))
button("Prepare developer image",lambda:run("Prepare"))
label("02    DESTINATION",10,"#a7bbdc")
choice=ttk.Combobox(side,textvariable=mode,values=["Single pin","Route"],state="readonly")
choice.pack(fill="x",pady=5)
choice.bind("<<ComboboxSelected>>",reset)
entry=tk.Entry(side,font=("Segoe UI",12),width=28)
entry.pack(fill="x",pady=5)
entry.bind("<Return>",search)
button("Find place or latitude, longitude",search)
tk.Label(side,textvariable=info,bg=bg,fg=mint).pack(pady=5)
button("Undo last point",lambda:(points.pop(),draw()) if points else None)
button("Clear map",reset)
label("03    ROUTE SPEED",10,"#a7bbdc")
ttk.Combobox(side,textvariable=speed,values=["Walk","Cycle","Drive"],state="readonly").pack(fill="x",pady=6)
button("Apply pin / start route",lambda:run("Pin" if mode.get()=="Single pin" else "Route"),True)
button("Stop and restore GPS",lambda:run("Restore"))
tk.Label(side,textvariable=status,bg=bg,fg="white",wraplength=260,justify="left").pack(anchor="w",pady=8)
view.add_left_click_map_command(add)
root.protocol("WM_DELETE_WINDOW",close)
root.mainloop()
