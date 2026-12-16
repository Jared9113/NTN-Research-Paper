% test_defer_off_regression.m
% With the deferral rule off, simulate_DAARS_run must reproduce
% regression_baseline_daars.mat (recorded with the pre-change code, commit
% 92130b9) EXACTLY - isequal, no tolerance. Variants per baseline entry:
%   (a) original DAARS_params (no defer_* fields at all)
%   (b) defer_max_s = 0 given explicitly, plus the in-loop self-check
%       (recomputes the Doppler state in-loop and asserts it equals the precompute)
%   (c) defer_max_s = 0 with defer_est_sigma_Hz = 500 (rule still off: no draws)
clc; clear;
B = load('regression_baseline_daars.mat');
N_UE = 50; sim_time = 600; dt = 0.1; N_steps = round(sim_time/dt);
variants = {'a: no defer fields', 'b: defer_max_s=0 + selfcheck', 'c: defer_max_s=0, sigma=500'};
nfail = 0;
for k = 1:numel(B.base)
    b = B.base(k);
    for v = 1:3
        P = B.P;
        if v == 2, P.defer_max_s = 0; P.defer_selfcheck = true; end
        if v == 3, P.defer_max_s = 0; P.defer_est_sigma_Hz = 500; end
        rng(b.seed); UE_pos = generate_UE_positions(N_UE, b.area);
        rng(b.seed+1000);
        [~, st] = evalc(['simulate_DAARS_run(sim_time,dt,N_steps,N_UE,b.area,2e9,3e8,1200e3,87.9,108*60,10,' ...
            '1e-3,8,1/20,1/450,P,195,[],UE_pos)']);
        ok = [isequal(st.success_rate, b.success_rate), isequal(st.avg_delay, b.avg_delay), ...
              isequal(st.avg_reps, b.avg_reps), isequal(st.slot_utilization, b.slot_utilization), ...
              isequal(st.msg_status, b.msg_status), st.n_deferred_msgs == 0];
        if all(ok), s = 'PASS'; else, s = 'FAIL'; nfail = nfail + 1; end
        fprintf('%s area=%3dkm seed=%d %-30s succ=%.6f delay=%.6f reps=%.6f util=%.6f  [succ delay reps util status nodefer]=%s\n', ...
            s, b.area/1e3, b.seed, variants{v}, st.success_rate, st.avg_delay, st.avg_reps, st.slot_utilization, mat2str(ok));
    end
end
if nfail == 0
    fprintf('ALL REGRESSION CHECKS PASSED (%d runs, exact equality)\n', 3*numel(B.base));
else
    error('test_defer_off_regression: %d run(s) differ from the baseline', nfail);
end
