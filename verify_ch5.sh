#!/usr/bin/env bash
# 5장 결과 검증 (읽기 전용). 사용: bash verify_ch5.sh [PetaLinux 프로젝트 경로]
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
exec python3 - "${1:-$here/petalinux_workspace/zcu104_dfxisp}" "${XSA:-$here/../JNU_DFXISP_AI/vivado_workspace/ch4_dpu/exports/ch4_dpu_normal.xsa}" <<'PY'
import hashlib, subprocess, sys
from pathlib import Path
prj, xsa = Path(sys.argv[1]), Path(sys.argv[2])
img = prj / "images/linux"
count = {"PASS": 0, "FAIL": 0, "미수행": 0}

def report(state, label, detail=""):
    count[state] += 1
    print(f"[{state}] {label}: {detail}")

def judge(ok, label, detail=""):
    report("PASS" if ok else "FAIL", label, detail)

def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

hw = prj / "project-spec/hw-description/system.xsa"
if hw.is_file() and xsa.is_file():
    judge(sha(hw) == sha(xsa), "1. 입력 XSA", f"4장 XSA와 해시 비교 {sha(hw)[:12]}")
else:
    report("미수행", "1. 입력 XSA", "프로젝트 또는 4장 XSA 없음")

dtb = img / "system.dtb"
def fdt(*args):
    return subprocess.run(["fdtget", *args], capture_output=True, text=True).stdout.strip()
def get(node, key, kind="s"):
    return fdt("-t", kind, str(dtb), node, key)

if dtb.is_file():
    nodes = [f"/pl-bus/{n}" for n in fdt("-l", str(dtb), "/pl-bus").split()]
    dpu = "/pl-bus/dpuczdx8g@a1000000"
    judge(get(dpu, "compatible") == "xlnx,dpuczdx8g-4.1" and get(dpu, "interrupt-names") == "dpu0_interrupt"
          and get(dpu, "interrupts", "x") == "0 59 4", "2. DPU 노드", dpu)
    uio = {get(n, "linux,uio-name"): n for n in nodes if get(n, "linux,uio-name")}
    want = {"isp-control": "0 a0000000 0 10000", "dfx-controller": "0 a2000000 0 10000",
            "checker": "0 a3000000 0 10000 0 a3010000 0 10000", "frame-idle-gpio": "0 a3020000 0 10000"}
    bad = [k for k, v in want.items() if k not in uio or get(uio[k], "reg", "x") != v
           or get(uio[k], "compatible") != "generic-uio"]
    judge(not bad, "3. UIO 제어 노드 4개", "불일치: " + ", ".join(bad) if bad else ", ".join(want))
    pool = "/reserved-memory/buffer@70000000"
    judge(get(pool, "reg", "x") == "0 70000000 0 1000000" and "no-map" in fdt("-p", str(dtb), pool).split(),
          "4. 예약 DDR", "0x70000000, 16 MiB, no-map")
    boot = get("/chosen", "bootargs")
    judge("cma=512M" in boot.split() and "uio_pdrv_genirq.of_id=generic-uio" in boot, "5. 부팅 인자", boot)
else:
    for label in ("2. DPU 노드", "3. UIO 제어 노드 4개", "4. 예약 DDR", "5. 부팅 인자"):
        report("미수행", label, "system.dtb 없음")

manifest, kernel = img / "rootfs.manifest", img / "Image"
if manifest.is_file() and kernel.is_file():
    pkgs = {line.split()[0] for line in manifest.read_text().splitlines() if line}
    has = lambda name: any(p == name or p.startswith(("lib" + name, name + "-")) for p in pkgs)
    missing = [n for n in ("vart", "xir", "vitis-ai-library", "python3-numpy", "python3-pillow") if not has(n)]
    extra = sorted(p for p in pkgs if p in ("xrt", "zocl"))
    judge(not missing and not extra, "6. rootfs 패키지", f"누락 {missing or '없음'}, 제외 대상 {extra or '없음'}")
    judge(b"xlnx,dpuczdx8g-4.1" in kernel.read_bytes(), "7. 커널 DPU 드라이버", "Image에 호환 문자열 포함")
else:
    report("미수행", "6. rootfs 패키지", "전체 빌드 전")
    report("미수행", "7. 커널 DPU 드라이버", "전체 빌드 전")

names = ["BOOT.BIN", "boot.scr", "Image", "system.dtb", "rootfs.ext4", "petalinux-sdimage.wic"]
missing = [n for n in names if not (img / n).is_file()]
if missing:
    report("미수행", "8. SD 이미지 산출물", "없음: " + ", ".join(missing))
else:
    report("PASS", "8. SD 이미지 산출물", f"WIC {(img / names[-1]).stat().st_size:,} B")

print("-" * 60)
print("요약: " + ", ".join(f"{k}={v}" for k, v in count.items()))
sys.exit(1 if count["FAIL"] else 0)
PY
