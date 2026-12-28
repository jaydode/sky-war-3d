import subprocess,sys,pathlib,json
prompt_file,output=sys.argv[1],sys.argv[2]
model=sys.argv[3] if len(sys.argv)>3 else "kimi-k3.1-pro"
helper=str(pathlib.Path.home()/"workspace/custom-connectors/custom.etage-deepseek/bin/etage_deepseek.py")
sys_file="/tmp/delegate-system.txt"
pathlib.Path(sys_file).write_text("You are a senior Godot 4.3 GDScript engineer. Return ONLY a unified diff for main.gd. No prose, no markdown fences. Context lines must match the excerpts exactly. Separate each location with its own @@ hunk header.")
cmd=["python3",helper,"chat","--host","api.routerking.ai","--model",model,
 "--prompt-file",prompt_file,"--system-file",sys_file,"--output",output,
 "--max-tokens","40000","--temperature","0.3","--timeout","900"]
r=subprocess.run(cmd,capture_output=True,text=True)
print(r.stdout[-2000:]);print(r.stderr[-500:],file=sys.stderr);print("rc",r.returncode)
