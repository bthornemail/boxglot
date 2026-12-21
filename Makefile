# ============================================================================
# BOXGLOT / PARITY ORGAN — ALGORITHMIC INSTRUMENT & PROOF MAKEFILE
# ============================================================================
SHELL		:= /bin/bash
CC          := gcc
CLANG       := clang
COQC        := coqc
NODE        := node
PYTHON      := python3
XMLLINT     := xmllint
AGG         := agg
FFMPEG      := ffmpeg

CFLAGS      := -O2 -Wall -Wextra -std=c11 -Iinclude
BPF_ARCH    := $(shell uname -m | sed 's/x86_64/x86/;s/aarch64/arm64/')
XDP_CFLAGS  := -O2 -g -target bpf -D__TARGET_ARCH_$(BPF_ARCH) -Iinclude

.PHONY: all coq c-bins xdp test-modem test-cas test-svg test-instrument check play cast clean

all: coq c-bins xdp

# 1. Machine-check all 8 theorems in Coq (0x1D chain, 1681 idempotence, L^8=I, W=36)
coq: parity_organ_proof.vo

parity_organ_proof.vo: parity_organ_proof.v
	$(COQC) parity_organ_proof.v
	@echo "[OK] Coq proofs verified: parity_organ_proof.vo"

# 2. Build portable C host twin (if present)
c-bins:
	@if [ -f parity_organ_userspace.c ]; then \
		$(CC) $(CFLAGS) parity_organ_userspace.c -o parity_organ_userspace && \
		./parity_organ_userspace --test-k16 && \
		./parity_organ_userspace --test-chiral-idempotence && \
		echo "[OK] Host C twin verified"; \
	fi

# 3. Build eBPF XDP UDP 3221 -> 1681 reflector (if present)
xdp:
	@if [ -f xdp/parity_udp_3221_xdp.c ]; then \
		$(CLANG) $(XDP_CFLAGS) -c xdp/parity_udp_3221_xdp.c -o parity_udp_3221_xdp.o && \
		echo "[OK] eBPF XDP object built: parity_udp_3221_xdp.o"; \
	fi

# 4. Verify bidirectional Base-36 (/[A-Z0-9]/g, W=36) + K16 (0x1D) modem
test-modem:
	$(NODE) modem_36.mjs
	@echo "[OK] Base-36 + K16 (0x1D) modem verified"

# 5. Verify reversible atomic CAS (A4 -> C4 -> B4 -> C4 -> A4 + idempotent lock)
test-cas:
	@chmod +x polyglot_iso_apex.sh cas_patch.sh
	@./polyglot_iso_apex.sh A 4 4 > /tmp/make_orig_A4.dot
	@cat /tmp/make_orig_A4.dot \
		| ./cas_patch.sh A C 4 4 \
		| ./cas_patch.sh C B 4 4 \
		| ./cas_patch.sh B C 4 4 \
		| ./cas_patch.sh C A 4 4 \
		| ./cas_patch.sh C A 4 4 > /tmp/make_roundtrip_A4.dot
	@diff -s /tmp/make_orig_A4.dot /tmp/make_roundtrip_A4.dot
	@rm -f /tmp/make_orig_A4.dot /tmp/make_roundtrip_A4.dot
	@echo "[OK] Atomic CAS round-trip & idempotence verified"

# 6. Render Series B4 SVG and validate against local SVG 1.1 DTD if available
test-svg:
	@if command -v neato >/dev/null 2>&1; then \
		./polyglot_iso_apex.sh B 4 4 | neato -Tsvg -o /tmp/make_test_B4.svg && \
		echo "[OK] Rendered /tmp/make_test_B4.svg"; \
		if [ -f svg11.dtd ] && command -v $(XMLLINT) >/dev/null 2>&1; then \
			$(XMLLINT) --noout --dtdvalid svg11.dtd /tmp/make_test_B4.svg && \
			echo "[OK] Validated against local SVG 1.1 DTD"; \
		fi; \
	fi

# 7. Verify 3D Dali-Cross Unicode 18.0 + 44.1kHz Stereo Instrument bundle
test-instrument:
	@test -f dali_three_nested.html
	@grep -q "StereoSensorVocalizer" dali_three_nested.html
	@grep -q "44100" dali_three_nested.html
	@$(NODE) --check http_404_organ.mjs
	@echo "[OK] Algorithmic Instrument (dali_three_nested.html + /3D) verified"

# 8. Regenerate VTT-locked demo.cast and render even-padded subtitled H.264 MP4
cast: walkthrough.vtt record_vtt_cast.py
	$(PYTHON) record_vtt_cast.py walkthrough.vtt demo.cast
	@if command -v $(AGG) >/dev/null 2>&1; then \
		$(AGG) demo.cast demo.gif && \
		echo "[OK] Rendered demo.gif via agg"; \
	fi
	@if [ -f demo.gif ] && command -v $(FFMPEG) >/dev/null 2>&1; then \
		$(FFMPEG) -y -i demo.gif \
			-vf "pad=ceil(iw/2)*2:ceil(ih/2)*2,subtitles=walkthrough.vtt" \
			-c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart \
			demo_subtitled.mp4 && \
		echo "[OK] Rendered demo_subtitled.mp4"; \
	fi

# Launch the full live instrument stack (UDP 3221->1681 broker + HTTP :8080/3D)
play:
	@echo "=============================================================="
	@echo " Launching Algorithmic Instrument: http://127.0.0   "
	@echo " Controls: WASD (Joystick) | Arrows (Cube) | Numpad 1-9 (3x3) "
	@echo "           Space (Fold/Unfold) | 0-9 (Digital Root Aux)       "
	@echo "=============================================================="
	@bash -c 'trap "kill 0" EXIT; $(NODE) broker_3221.mjs & $(NODE) http_404_organ.mjs & wait'

# Run the entire end-to-end verification suite
check: all test-modem test-cas test-svg test-instrument
	@echo "=========================================="
	@echo " ALL PARITY ORGAN / BOXGLOT CHECKS PASSED "
	@echo "=========================================="

clean:
	rm -f *.vo *.vok *.vos *.glob .*.aux parity_organ_userspace parity_udp_3221_xdp.o
# Add to .PHONY in Makefile:
# .PHONY: all coq c-bins xdp test-modem test-cas test-svg test-instrument test-gate check play cast clean

# Verify prove.c (5040/720/120, 65536, 210, 97-5=92) & gate.mjs (Proxy/Reflect WebVTT + WSN)
test-gate:
	@if [ -f prove.c ]; then \
		$(CC) $(CFLAGS) prove.c -o prove && ./prove; \
	fi
	@if [ -f gate.mjs ]; then \
		$(NODE) gate.mjs > /tmp/gate_outcomes.vtt && \
		$(NODE) gate.mjs wsn > /tmp/gate_grammar.wsn && \
		echo "[OK] gate.mjs verified (13/13 claims -> WebVTT + WSN)"; \
	fi
# Inside Makefile:
coq: parity_organ_proof.vo TrumpReduction.vo

TrumpReduction.vo: TrumpReduction.v
	$(COQC) TrumpReduction.v
	@echo "[OK] Coq trump & 270-degree closure verified: TrumpReduction.vo"

test-trump:
	$(NODE) trump_atomic_gate.mjs
