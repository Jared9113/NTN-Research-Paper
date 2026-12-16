#!/bin/bash
cd "C:/Users/Hp/Documents/NTN_LEO_Simulation"
R=./rerun_logs/tools/run_one.sh
laneA() {
  # experiment12: resume loop until the final results file exists (max 15 attempts)
  t0=$(date +%s); a=0; : > rerun_logs/experiment12_duration_sweep.log
  while [ ! -f experiment12_duration_sweep_results.mat ] && [ $a -lt 15 ]; do
    a=$((a+1)); echo "=== experiment12 attempt $a start $(date '+%F %T') ===" >> rerun_logs/experiment12_duration_sweep.log
    "/c/Program Files/Polyspace/R2019a/bin/matlab.exe" -batch "experiment12_duration_sweep" >> rerun_logs/experiment12_duration_sweep.log 2>&1
    echo "=== experiment12 attempt $a end $(date '+%F %T') exit=$? ===" >> rerun_logs/experiment12_duration_sweep.log
  done
  st=OK; [ -f experiment12_duration_sweep_results.mat ] || st=FAILED
  printf "%s\t%s\t%d\t%d\n" experiment12_duration_sweep $st $a $(( $(date +%s)-t0 )) >> rerun_logs/status.tsv
  $R plot_success_vs_pass_duration; $R correlated_fading_experiment; $R correlated_fading_rho1_experiment; $R plot_Doppler_PER_mapping
}
laneB() { $R plot_slot_utilization_vs_traffic_200; $R plot_slot_utilization_vs_traffic; $R plot_success_vs_pass_duration_shortend; $R experiment3_trem_error_sweep_30s; $R per_sensitivity_analysis; }
laneC() { $R plot_reps_vs_success_tradeoff_200; $R plot_reps_vs_success_tradeoff; $R plot_reps_vs_success_tradeoff_800km; $R delay_cdf_200mc; $R plot_delay_CDF_avg; $R plot_paging_success_vs_UE_position; }
laneD() { $R plot_success_vs_pass_duration_final; $R experiment3_trem_error_sweep; $R per_sensitivity_analysis_200; $R plot_ablation_study_200; $R plot_ablation_study; $R plot_baseline_comparison; }
laneA > rerun_logs/laneA.out 2>&1 &
sleep 5; laneB > rerun_logs/laneB.out 2>&1 &
sleep 5; laneC > rerun_logs/laneC.out 2>&1 &
sleep 5; laneD > rerun_logs/laneD.out 2>&1 &
wait
echo ALL_LANES_DONE
