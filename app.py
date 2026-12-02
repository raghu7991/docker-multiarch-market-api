import os,platform,shutil,socket,subprocess
from flask import Flask,jsonify

app = Flask(__name__)

def binary_arch(path):
    with open(path, "rb") as f:
        header = f.read(20)
    machine = int.from_bytes(header[18:20], 'little')
    return {0x3E: 'x86_64', 0x28: 'arm', 0xB7: 'aarch64'}.get(machine, hex(machine))

@app.get("/health")
def health():
    return jsonify({"status": "ok"})

@app.get("/info")
def info():
    return jsonify(
        arch=platform.machine(),
        served_by=socket.gethostname(),
        version=os.getenv("APP_VERRSION","dev")
        )


@app.get("/tools")
def tools():
    yq_path = shutil.which("yq")
    container_arch = platform.machine()
    yq_arch = binary_arch(yq_path)
    try:
        yq_version = subprocess.run([yq_path, "--version"], capture_output=True, text=True).stdout.strip()
    except Exception as e:
        yq_version = f"Failed to get version: {str(e)}"
    return jsonify(
        yq_binary_arch=yq_arch,
        match=(container_arch == yq_arch), 
        container_arch=container_arch,
        yq_version=yq_version
    )
