% test_defer_logic.m
% Unit tests for the Doppler-clean time (deferral) rule in simulate_DAARS_run.m.
% Synthetic decision categories are injected through the test-only hook
% DAARS_params.defer_test_dec_cat (N_steps x N_UE), which replaces ONLY the
% category the deferral decision sees; the true residual Doppler (Nrep, PER)
% is untouched. One UE, 100 km area, 600 s; a seed is searched so that a
% suitable message exists for each case.
clc; clear;
N_UE = 1; area = 100e3; sim_time = 600; dt = 0.1; N = round(sim_time/dt);
P.DNrep_1=1; P.DNrep_2=2; P.DNrep_3=3; P.DNrep_priority=1;
P.Twindow_threshold=30; P.DNrep_window=1; P.Nrep_max=5;
curr = ((1:N)-1)*dt;               % curr_time of each step, as in the simulator
nfail = 0;
check = @(cond, msg) report(cond, msg);

% ---- helper: one run ------------------------------------------------------
run1 = @(seed, Pp, nslots) run_daars(seed, Pp, nslots, N_UE, area, sim_time, dt, N);

%% Case 1: Critical now, Clean 20 steps later
[seed, tgt, ta, st0] = find_case(@(st, i, ta) st.msg_queue(i,3)==1 && ta > 100 && ta + 25 < N ...
    && all(st.debug.link_matrix(ta:ta+25,1)), run1, P, 8, curr);
D = ones(N, N_UE); D(ta:ta+19, 1) = 4;          % Critical for 20 steps, Clean from step ta+20
Pd = P; Pd.defer_test_dec_cat = D; Pd.defer_return_debug = true;
fprintf('Case 1: seed=%d, target msg %d arrives t=%.2f s, first eligible step %d\n', seed, tgt, st0.msg_queue(tgt,4), ta);
check(st0.msg_attempt_time(tgt) == curr(ta), sprintf('rule off: attempted at its arrival step (t=%.1f s)', curr(ta)));
Pd.defer_max_s = 5;   st = run1(seed, Pd, 8);
check(st.debug.steps_to_good(ta,1) == 20, 'steps_to_good at arrival = 20');
check(st.msg_ever_deferred(tgt), 'defer_max_s=5 s (>= 2 s): message is held');
check(st.msg_attempt_time(tgt) == curr(ta+20), sprintf('defer_max_s=5 s: first scheduled exactly at step ta+20 (t=%.1f s), got %.1f s', curr(ta+20), st.msg_attempt_time(tgt)));
check(abs(st.msg_defer_time(tgt) - 2.0) < 1e-9, sprintf('held for 2.0 s (got %.3f s)', st.msg_defer_time(tgt)));
check(st.max_defer_episode_s <= 5 + 1e-9, 'no hold episode longer than defer_max_s');
Pd.defer_max_s = 1;   st = run1(seed, Pd, 8);
check(~st.msg_ever_deferred(tgt) && st.msg_attempt_time(tgt) == curr(ta), 'defer_max_s=1 s (< 2 s): scheduled immediately, not held');
check(st.max_defer_episode_s <= 1 + 1e-9, 'no hold episode longer than defer_max_s');

%% Case 2: never clean within the pass -> never held
D = ones(N, N_UE); D(ta:end, 1) = 4;
Pd = P; Pd.defer_test_dec_cat = D; Pd.defer_max_s = 1e6; Pd.defer_return_debug = true;
st = run1(seed, Pd, 8);
check(isinf(st.debug.steps_to_good(ta,1)), 'Case 2: steps_to_good = Inf');
check(~st.msg_ever_deferred(tgt) && st.msg_attempt_time(tgt) == curr(ta), 'Case 2: never-clean UE is never held (scheduled at arrival)');
check(st.n_deferred_msgs == 0, sprintf('Case 2: no message of this UE held at all after the Critical onset (n_deferred=%d)', st.n_deferred_msgs));

%% Case 3: already Moderate (or Clean) -> never held
D = ones(N, N_UE); D(ta:ta+19, 1) = 2;          % Moderate now, Clean later
Pd = P; Pd.defer_test_dec_cat = D; Pd.defer_max_s = 1e6;
st = run1(seed, Pd, 8);
check(~st.msg_ever_deferred(tgt) && st.msg_attempt_time(tgt) == curr(ta), 'Case 3: Moderate-now UE is never held');
Pd.defer_test_dec_cat = 2*ones(N, N_UE); st = run1(seed, Pd, 8);
check(st.n_deferred_msgs == 0, 'Case 3: all-Moderate UE: no message ever held');
Pd.defer_test_dec_cat = ones(N, N_UE); st = run1(seed, Pd, 8);
check(st.n_deferred_msgs == 0, 'Case 3: all-Clean UE: no message ever held');
% Severe-now (cat 3) IS held with the default defer_min_cat = 3
D = ones(N, N_UE); D(ta:ta+19, 1) = 3; Pd.defer_test_dec_cat = D; Pd.defer_max_s = 5; st = run1(seed, Pd, 8);
check(st.msg_ever_deferred(tgt) && st.msg_attempt_time(tgt) == curr(ta+20), 'Case 3b: Severe-now UE is held until Clean (default defer_min_cat=3)');

%% Case 4: deferred message never becomes schedulable before the end -> failure
% 1 slot per step. Target = a registration message arriving 40-90 s before
% the end (Trem >= 30 s at arrival, so Nrep = 1 fits). The injected decision
% category says Critical until the LAST step, Clean only at the last step;
% there Trem = 0 adds the window boost (Nrep = 2 > 1 slot), so it can never
% be scheduled and must count as a failure.
[seed4, tgt4, ta4, st40] = find_case(@(st, i, ta) st.msg_queue(i,1)==2 && st.msg_queue(i,3)==1 ...
    && (N-ta)*dt > 40 && (N-ta)*dt < 90 && all(st.debug.link_matrix(ta:N,1)) ...
    && ~isnan(st.msg_attempt_time(i)), run1, P, 1, curr);
fprintf('Case 4: seed=%d, registration msg %d arrives t=%.2f s (%.1f s before end)\n', seed4, tgt4, st40.msg_queue(tgt4,4), (N-ta4)*dt);
check(st40.msg_status(tgt4) ~= 0 && ~isnan(st40.msg_attempt_time(tgt4)), 'Case 4, rule off: the message is attempted');
D = ones(N, N_UE); D(ta4:N-1, 1) = 4;
Pd = P; Pd.defer_test_dec_cat = D; Pd.defer_max_s = 200;
st = run1(seed4, Pd, 1);
check(st.msg_ever_deferred(tgt4), 'Case 4: message is held');
check(isnan(st.msg_attempt_time(tgt4)), 'Case 4: never scheduled');
check(st.msg_status(tgt4) == -1, 'Case 4: counts as a failure (status -1)');
Ntot = size(st.msg_queue,1);
check(abs(st.success_rate - sum(st.msg_status==1)/Ntot) < 1e-15, 'Case 4: success rate is out of ALL generated messages');

%% Case 5: estimate-noise stream does not touch the main random stream
% Rule active (defer_max_s > 0, sigma > 0) but defer_min_cat = 5 can never be
% met, so nothing is held: results must equal the rule-off run exactly.
Pd = P; Pd.defer_max_s = 90; Pd.defer_est_sigma_Hz = 500; Pd.defer_min_cat = 5;
stA = run_daars(11, P, 8, 50, 800e3, sim_time, dt, N);
stB = run_daars(11, Pd, 8, 50, 800e3, sim_time, dt, N);
check(isequal(stA.msg_status, stB.msg_status) && isequal(stA.success_rate, stB.success_rate) ...
    && isequal(stA.avg_delay, stB.avg_delay) && stB.n_deferred_msgs == 0, ...
    'Case 5: sigma=500 noise draws (separate RandStream) leave main-stream results unchanged');

%% Case 6: oracle rule at 800 km - invariants
Pd = P; Pd.defer_max_s = 30; st = run_daars(11, Pd, 8, 50, 800e3, sim_time, dt, N);
fprintf('Case 6: 800 km, defer_max_s=30: n_deferred=%d, mean hold=%.2f s, max episode=%.2f s, max total=%.2f s\n', ...
    st.n_deferred_msgs, st.mean_defer_time_s, st.max_defer_episode_s, st.max_defer_time_s);
check(st.n_deferred_msgs > 0, 'Case 6: rule triggers at 800 km');
check(st.max_defer_episode_s <= 30 + 1e-9, 'Case 6: no hold episode exceeds defer_max_s');
check(st.success_rate <= st.oracle_success_bound, 'Case 6: success <= unlimited-retry oracle bound');

global NFAIL
if isempty(NFAIL) || NFAIL == 0
    fprintf('ALL DEFERRAL LOGIC TESTS PASSED\n');
else
    error('test_defer_logic: %d check(s) FAILED', NFAIL);
end

% ---------------------------------------------------------------------------
function st = run_daars(seed, P, nslots, N_UE, area, sim_time, dt, N)
P.defer_return_debug = true;
rng(seed); UE_pos = generate_UE_positions(N_UE, area);
rng(seed + 1000);
[~, st] = evalc('simulate_DAARS_run(sim_time,dt,N,N_UE,area,2e9,3e8,1200e3,87.9,108*60,10,1e-3,nslots,1/20,1/450,P,195,[],UE_pos)');
end

function [seed, tgt, ta, st] = find_case(pred, run1, P, nslots, curr)
for seed = 1:200
    st = run1(seed, P, nslots);
    for i = 1:size(st.msg_queue,1)
        ta = find(st.msg_queue(i,4) <= curr, 1);
        if ~isempty(ta) && pred(st, i, ta)
            tgt = i; return;
        end
    end
end
error('no suitable synthetic case found');
end

function report(cond, msg)
global NFAIL
if isempty(NFAIL), NFAIL = 0; end
if cond, fprintf('  PASS  %s\n', msg); else, fprintf('  FAIL  %s\n', msg); NFAIL = NFAIL + 1; end
end
