# Script de simulación para ModelSim-Altera
# Uso (en la consola de ModelSim, desde la carpeta raíz del proyecto):
#   cd C:/ruta/al/proyecto
#   do sim/run_modelsim.do
transcript file sim/modelsim_transcript.txt
vlib work
vcom -93 rtl/pkg_mcu.vhd rtl/reset_sync.vhd rtl/GeneradorEnable.vhd \
     rtl/ProgramCounter.vhd rtl/Registro8Bit.vhd rtl/BancoRegistros.vhd \
     rtl/ALU.vhd rtl/MemoriaPrograma.vhd rtl/ControlUnit.vhd \
     rtl/Microcontrolador.vhd rtl/MemoriaDatos.vhd rtl/PuertosES.vhd \
     rtl/MapaMemoria.vhd rtl/Pantallas.vhd rtl/top_system.vhd
vcom -93 sim/tb_Microcontrolador.vhd sim/tb_top_system.vhd

# ---------------- 1) Núcleo: tb_Microcontrolador ----------------
vsim -t ns -quiet work.tb_Microcontrolador
run -all
quit -sim

# ---------------- 2) Sistema completo: tb_top_system ----------------
vsim -t ns work.tb_top_system
add wave -divider "Entradas"
add wave sim:/tb_top_system/clk sim:/tb_top_system/rst_n
add wave -radix binary sim:/tb_top_system/SW
add wave sim:/tb_top_system/ldr_in sim:/tb_top_system/temp_in
add wave -divider "CPU"
add wave -radix hex sim:/tb_top_system/DUT/dbg_pc sim:/tb_top_system/DUT/dbg_ir
add wave sim:/tb_top_system/DUT/u_mcu/u_cu/current_state
add wave -radix hex sim:/tb_top_system/DUT/u_mcu/u_regs/regs
add wave sim:/tb_top_system/DUT/u_mcu/z_flag
add wave -divider "Bus de datos"
add wave -radix hex sim:/tb_top_system/DUT/mem_addr sim:/tb_top_system/DUT/mem_wdata
add wave sim:/tb_top_system/DUT/mem_we
add wave -radix hex sim:/tb_top_system/DUT/u_ram/RAM_CONTENT
add wave -divider "Puertos y actuadores"
add wave -radix hex sim:/tb_top_system/DUT/in_port sim:/tb_top_system/DUT/out_port
add wave sim:/tb_top_system/luz_out sim:/tb_top_system/vent_out
add wave -radix binary sim:/tb_top_system/LEDG
run -all
wave zoom full
