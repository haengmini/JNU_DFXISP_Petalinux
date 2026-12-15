# JNU_DFXISP_Petalinux — 5장. DFXISP 통합 설계의 PetaLinux 빌드

AMD ZCU104(`xczu7ev-ffvc1156-2-e`) 기반 **DFXISP** 튜토리얼의 5장 저장소입니다. DFX 전환 회로, ISP, DPU가 들어 있는 통합 하드웨어(XSA)를 **PetaLinux 2024.1**로 리눅스 이미지(부팅 파일과 rootfs, SD용 WIC)로 만드는 과정을 다룹니다. 이 장은 **PC만 사용**하며, 보드에 굽고 부팅해 DPU와 ISP 제어 장치가 보이는지 확인하는 단계는 6장에서 합니다.

## 부록: PetaLinux 입문 실습 (선택 사항)

PetaLinux가 처음이라면 이 장 전에 [`appendix/JNU_Lab_Petalinux`](appendix/JNU_Lab_Petalinux/)의 **행렬 곱셈 가속기** 실습을 해 보시길 권합니다. HLS 가속기를 Vivado와 PetaLinux에 통합해 UIO로 제어하는 흐름을 작은 예제로 익힙니다. **선택 사항**이며, 5장은 부록의 파일을 사용하지 않습니다. 이 장은 그 흐름을 이미 안다고 가정합니다.

- **출처:** 부록은 제주대학교 임베디드 시스템 연구실 소속 **Tran Van Dinh**의 [Xilinx-PetaLinux-Based-FPGA-Acceleration-Design-Tutorial](https://github.com/vandinhtranengg/Xilinx-PetaLinux-Based-FPGA-Acceleration-Design-Tutorial/)을 바탕으로 합니다. 저작권은 원작자에게 있으며, 인용하거나 재사용할 때는 원작자와 원본 저장소를 함께 밝혀 주세요.
- 한글 정리: 제주대학교 임베디드 시스템 설계 연구실.

## 이 장이 다루는 범위

| 단계 | 내용 | 상태 |
|---|---|---|
| 5.1 | PetaLinux 환경과 입력 파일(XSA) 준비 | [PDF](docs/ch5_petalinux.pdf) 작성, 빌드·패키징 실행 확인 완료(부팅은 6장) |
| 5.2 | 프로젝트 생성과 하드웨어 설명 가져오기 | [PDF](docs/ch5_petalinux.pdf) 작성, 빌드·패키징 실행 확인 완료(부팅은 6장) |
| 5.3 | 커널 설정, 디바이스 트리(UIO, 예약 메모리), DPU 드라이버 | [PDF](docs/ch5_petalinux.pdf) 작성, 빌드·패키징 실행 확인 완료(부팅은 6장) |
| 5.4 | rootfs 구성(Vitis AI 런타임, Python 패키지) | [PDF](docs/ch5_petalinux.pdf) 작성, 빌드·패키징 실행 확인 완료(부팅은 6장) |
| 5.5 | 빌드와 부팅 파일 패키징 | [PDF](docs/ch5_petalinux.pdf) 작성, 빌드·패키징 실행 확인 완료(부팅은 6장) |
| 5.6 | 산출물 점검(PC): 디바이스 트리 역컴파일로 DPU·UIO·예약 메모리 확인, 이미지 해시 기록 | [PDF](docs/ch5_petalinux.pdf) 작성, 빌드·패키징 실행 확인 완료(부팅은 6장) |

- **입력:** DFX·ISP·DPU가 들어 있는 통합 설계의 XSA. 이 장은 4장에서 내보낸 `ch4_dpu_normal.xsa`를 사용합니다.
- **산출물:** `BOOT.BIN`, 커널 이미지와 부팅 스크립트, rootfs, SD용 WIC.
- DPU는 B4096이며 지문은 `0x101000056010407`입니다. 보드에서 지문(`xdputil query`)과 `/dev/dpu`, UIO를 확인하는 과정은 6장에서 합니다.

## 구성

```text
JNU_DFXISP_Petalinux/
├── appendix/       # 부록: PetaLinux 입문 실습(선택 사항, 출처는 위 참조)
├── docs/
│   ├── ch5_petalinux.pdf         # 5장 튜토리얼 문서 (문서형 PDF)
│   └── ch5_petalinux_slides.pdf  # 5장 튜토리얼 슬라이드 (슬라이드형 PDF)
├── recipes-vitis-ai/  # Vitis AI PetaLinux 레시피(AMD Vitis AI 기반, Apache-2.0, XRT 없이 빌드하도록 수정)
├── verify_ch5.sh   # 결과 검증(읽기 전용)
└── README.md
```

PetaLinux 프로젝트 자체(`build/`, `images/` 등)는 수십 GB의 빌드 산출물이므로 저장소에 올리지 않고 로컬에만 둡니다.

## 시작하기

1. 아래 두 가지 형식 중 편한 문서를 선택해 절차를 따라 진행합니다.
   - **문서형(Word 기반) PDF:** [docs/ch5_petalinux.pdf](docs/ch5_petalinux.pdf)
   - **슬라이드형(PPTX 기반) PDF:** [docs/ch5_petalinux_slides.pdf](docs/ch5_petalinux_slides.pdf)
2. 빌드 완료 후 결과 점검(읽기 전용):

```bash
bash verify_ch5.sh
```

## 전체 튜토리얼 저장소

| 구분 | 내용 | 저장소 |
|---|---|---|
| 전체 안내 | 튜토리얼 목차 및 테스트 데이터셋(`Dataset/`) | [JNU_DFXISP_Tutorials](https://github.com/haengmini/JNU_DFXISP_Tutorials) |
| 1장 | Vitis HLS로 Normal ISP 생성 | [JNU_DFXISP_ISP](https://github.com/haengmini/JNU_DFXISP_ISP) |
| 2장 | DFX 전환 제어 회로와 부분 재구성 통합 | [JNU_DFXISP_DFX](https://github.com/haengmini/JNU_DFXISP_DFX) |
| 3 · 4장 | Vitis AI 양자화·컴파일, Vivado DPU 통합 및 XSA 생성 | [JNU_DFXISP_AI](https://github.com/haengmini/JNU_DFXISP_AI) |
| 5장 | 통합 XSA로 PetaLinux 이미지 빌드·패키징 (현재 저장소) | [JNU_DFXISP_Petalinux](https://github.com/haengmini/JNU_DFXISP_Petalinux) |
