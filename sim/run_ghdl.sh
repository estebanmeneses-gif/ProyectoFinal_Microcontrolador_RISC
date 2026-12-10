#!/usr/bin/env bash
# Compila y simula el proyecto con GHDL (https://github.com/ghdl/ghdl)
# Uso: ./sim/run_ghdl.sh    (desde la carpeta raíz del proyecto)
set -e
cd "$(dirname "$0")/.."
mkdir -p sim/out && cd sim/out
FLAGS="--std=93c -C"
RTL="pkg_mcu reset_sync GeneradorEnable ProgramCounter Registro8Bit BancoRegistros ALU
     MemoriaPrograma ControlUnit Microcontrolador MemoriaDatos PuertosES MapaMemoria
     Pantallas top_system"
for f in $RTL; do ghdl -a $FLAGS ../../rtl/$f.vhd; done
for tb in tb_Microcontrolador tb_top_system; do
    ghdl -a $FLAGS ../$tb.vhd
    ghdl -e $FLAGS $tb
    echo "===== $tb ====="
    ghdl -r $FLAGS $tb --vcd=$tb.vcd --ieee-asserts=disable-at-0
done 2>&1 | tee sim_log.txt
