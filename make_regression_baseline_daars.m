% make_regression_baseline_daars.m
% Records the DAARS regression baseline BEFORE the deferral rule exists.
% Seeding mechanism: rng(seed) -> generate_UE_positions (the same paired
% UE_pos draw mechanism the drivers use), then rng(seed+1000) immediately
% before simulate_DAARS_run so arrivals/fading/success draws are fixed.
% Parameters = main-paper DAARS settings (comprehensive_baseline_comparison.m).
% Seeds 1-3 at the default 100 km area (required), plus the same seeds at
% 800 km (extra: exercises the Severe/Critical categories).
clc; clear;
seeds = [1 2 3]; areas = [100e3 800e3];
N_UE = 50; sim_time = 600; dt = 0.1; N_steps = round(sim_time/dt);
P.DNrep_1=1; P.DNrep_2=2; P.DNrep_3=3; P.DNrep_priority=1;
P.Twindow_threshold=30; P.DNrep_window=1; P.Nrep_max=5;
base = struct('area',{},'seed',{},'success_rate',{},'avg_delay',{},'avg_reps',{},'slot_utilization',{},'msg_status',{});
for a = areas
    for s = seeds
        rng(s); UE_pos = generate_UE_positions(N_UE, a);
        rng(s+1000);
        st = simulate_DAARS_run(sim_time,dt,N_steps,N_UE,a,2e9,3e8,1200e3,87.9,108*60,10, ...
            1e-3,8,1/20,1/450,P,195,[],UE_pos);
        base(end+1) = struct('area',a,'seed',s,'success_rate',st.success_rate,'avg_delay',st.avg_delay, ...
            'avg_reps',st.avg_reps,'slot_utilization',st.slot_utilization,'msg_status',st.msg_status); %#ok<SAGROW>
        fprintf('BASELINE area=%dkm seed=%d succ=%.6f delay=%.6f reps=%.6f util=%.6f nmsg=%d\n', a/1e3, s, ...
            st.success_rate, st.avg_delay, st.avg_reps, st.slot_utilization, numel(st.msg_status));
    end
end
save('regression_baseline_daars.mat','base','seeds','areas','P');
fprintf('Saved regression_baseline_daars.mat\n');
