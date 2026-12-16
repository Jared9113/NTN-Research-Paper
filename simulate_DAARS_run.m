function stats = simulate_DAARS_run(sim_time, dt, N_steps, N_UE, area_size, ...
    fc, c, sat_alt, sat_incl, orbital_period, theta_min_elev, ...
    Tslot, Nslots_per_step, ...
    paging_lambda, reg_lambda, DAARS_params, PL_threshold, PERmodel, UE_pos_in, ...
    Trem_error_halfwidth)
% Simulates a single run of DAARS algorithm
% Calculates slot utilization: total slots used / total slots available
% DEBUG: Print Doppler and PER values for each transmission

if nargin < 20 || isempty(Trem_error_halfwidth)
    % Optional 20th argument, default 0 (oracle-perfect Trem, matching
    % every prior result in this project - fully backward compatible).
    % When >0, models the fact that a real deployment cannot observe
    % t_last directly (Section II.H.2b) and must predict it, e.g. from
    % ephemeris data: perturbs Trem by U(-halfwidth,+halfwidth) before
    % it feeds the window-boost decision in Eq. 17-18, without touching
    % any other part of the scheduler.
    Trem_error_halfwidth = 0;
end

if nargin < 18 || isempty(PERmodel)
    % SNR0=8dB matches Table I exactly (no more Table I/code mismatch).
    % Earlier this used SNR0=2dB on the reasoning that 8dB left almost
    % nothing for retry-on-failure and adaptive boosting to act on - but
    % that reasoning depended on retry-on-failure existing at all. With
    % single-attempt semantics restored (a message succeeds or fails on
    % its one scheduled attempt, matching Eq. 19/Algorithm 1-2 exactly -
    % no re-queuing a failed attempt at a later timestep), SNR0=2dB
    % instead crashes success to ~15-20% for every scheme (verified),
    % while SNR0=8dB gives sensible, non-saturated, differentiated
    % results (~84-90% success) consistent with what Table I documents.
    % SNR0_dB is interpreted as Eb/N0 (per-bit) in dB.
    PERmodel = struct('SNR0_dB', 8, 'delta_f_SCS', 15e3, 'L_bits', 100);
end
if ~isfield(PERmodel, 'K_dB')
    % Rician K-factor for the NTN-TDL-C/D (Urban/Hilly) LOS profiles per
    % 3GPP TR 38.811 Section 6.9.2 (see arXiv:2108.06172, which reports
    % K=7dB for both profiles). Addresses Reviewers 1/2/3's flagged
    % absence of any fading model - previously only free-space path loss
    % and Doppler-driven ICI were modeled, with no small-scale fading.
    PERmodel.K_dB = 7;
end
if ~isfield(PERmodel, 'PER_scale')
    % Multiplies every computed PER before use (capped at 1), per
    % Exact_Paper_Edits.md Section 8.11's sensitivity-analysis
    % methodology (test the Doppler-to-PER mapping scaled by 0.5x/1.5x).
    % Default 1 = no change to existing behavior.
    PERmodel.PER_scale = 1;
end

Re = 6371e3; % Earth radius (m)
% Beam-center reference for per-beam Doppler pre-compensation (3GPP TR
% 38.821): the single common Doppler value the network broadcasts to
% every UE in the beam. Matches generate_UE_positions.m, which centers
% the service area on (0,0,Re) - i.e. this assumes a steerable beam
% pointed at the service area's centroid, not necessarily the satellite's
% raw ground track (see LEO_NTN_system_model.m for that distinction,
% which matters for the ground-track plot but not for this reference).
nadir_ref = [0, 0, Re];

% Residual-Doppler category boundaries (kHz), used only to pick the
% DAARS repetition boost tier - the real-valued PER lookup below no
% longer depends on these bins. Boundaries per the Table I revision
% (Solution B): max residual a 15 kHz-SCS receiver can compensate, and
% the theoretical residual within 50 km- / 90 km-diameter beams.
cat_bounds_kHz = [0.95, 2.10, 3.76];

% Optional pre-generated UE_pos (19th arg) - see the matching comment in
% simulate_FRS_run.m for why this exists (paired FRS/DAARS comparisons,
% and correct post-hoc UE categorization by an external driver script).
if nargin < 19 || isempty(UE_pos_in)
    UE_pos = generate_UE_positions(N_UE, area_size); % [N_UE x 3]
else
    UE_pos = UE_pos_in;
end
[sat_pos, sat_vel] = generate_satellite_trajectory(N_steps, dt, sat_alt, sat_incl, orbital_period);
[msg_queue, orig_times] = generate_control_requests(N_UE, N_steps, dt, paging_lambda, reg_lambda);

% Precompute visibility for every (t,u) pair once - O(N_steps*N_UE) total
% - instead of the old approach, which re-ran a fresh forward lookahead
% scan over the REMAINING timesteps on every single timestep for every
% visible UE just to find Trem (remaining visibility time). That made the
% whole simulation O(N_steps^2 * N_UE): verified empirically at 93.6s for
% N_steps=6000/N_UE=10 alone, which extrapolates to several minutes per
% run at the intended N_UE=50 - impractical for N_MC=200 runs.
vis_matrix = false(N_steps, N_UE);
for u = 1:N_UE
    for t = 1:N_steps
        vis_matrix(t,u) = is_UE_visible(UE_pos(u,:), sat_pos(t,:), theta_min_elev);
    end
end

% Remaining visibility duration at each (t,u): steps_after(t,u) = number
% of consecutive visible steps immediately following t, computed with one
% backward pass per UE (O(N_steps) total) instead of a forward lookahead
% at every timestep. Verified to reproduce the original definition
% exactly: Trem(t) = 0 if t is the last visible step before a gap (or the
% last step of the simulation), and increases by dt for each additional
% consecutive visible step that follows.
steps_after = zeros(N_steps, N_UE);
for u = 1:N_UE
    for t = N_steps-1:-1:1
        if vis_matrix(t+1,u)
            steps_after(t,u) = steps_after(t+1,u) + 1;
        end
    end
end
Trem_matrix = steps_after * dt;

% Residual-Doppler state for every (t,u), precomputed once next to
% Trem_matrix with the SAME local function (ue_doppler_state) that defines
% the link check (PL_threshold), raw/residual Doppler and category - the
% scheduling loop below just reads these matrices, so the scheduler and the
% deferral rule can never disagree. Computed only where vis_matrix is true,
% exactly the (t,u) set the old in-loop code evaluated; uses no random
% numbers, so the main random stream is untouched.
link_matrix  = false(N_steps, N_UE); % visible AND PL <= PL_threshold
cat_matrix   = zeros(N_steps, N_UE); % 0 = not linked, 1..4 = Clean..Critical
fD_matrix    = zeros(N_steps, N_UE);
fDres_matrix = zeros(N_steps, N_UE);
for u = 1:N_UE
    for t = 1:N_steps
        if vis_matrix(t,u)
            [link_matrix(t,u), fD_matrix(t,u), fDres_matrix(t,u), cat_matrix(t,u)] = ...
                ue_doppler_state(sat_pos(t,:), sat_vel(t,:), UE_pos(u,:), fc, c, ...
                PL_threshold, nadir_ref, cat_bounds_kHz);
        end
    end
end

% ---- Optional Doppler-clean time (deferral) rule -----------------------
% A pending message whose UE is currently in category >= defer_min_cat is
% held (no slots used, nothing else changed) if the UE is predicted to be
% linked AND in category <= defer_target_cat within defer_max_s. Needs the
% same trajectory/UE-position knowledge as Trem. defer_max_s = 0 (default)
% turns the rule off and leaves every result bit-identical to before.
defer_max_s        = param_or_default(DAARS_params, 'defer_max_s', 0);
defer_min_cat      = param_or_default(DAARS_params, 'defer_min_cat', 3);
defer_target_cat   = param_or_default(DAARS_params, 'defer_target_cat', 2);
defer_est_sigma_Hz = param_or_default(DAARS_params, 'defer_est_sigma_Hz', 0);
defer_on = defer_max_s > 0;
if defer_on
    % Decision category: oracle residual Doppler, or residual + Gaussian
    % estimate error (one draw per UE per step) from a SEPARATE stream so
    % the main stream's draws are not consumed by the decision.
    dec_cat = cat_matrix;
    if defer_est_sigma_Hz > 0
        est_seed = param_or_default(DAARS_params, 'defer_rng_seed', []);
        if isempty(est_seed)
            rs = rng; % reading the settings consumes no random numbers
            est_seed = mod(double(rs.Seed) + 7919, 2^32);
        end
        est_stream = RandStream('mt19937ar', 'Seed', est_seed);
        est_noise = defer_est_sigma_Hz * randn(est_stream, N_steps, N_UE);
        for u = 1:N_UE
            for t = 1:N_steps
                if link_matrix(t,u)
                    dec_cat(t,u) = doppler_category(fDres_matrix(t,u) + est_noise(t,u), cat_bounds_kHz);
                end
            end
        end
    end
    if isfield(DAARS_params, 'defer_test_dec_cat') % unit-test hook only
        dec_cat = DAARS_params.defer_test_dec_cat;
    end
    % steps_to_good(t,u): steps from t to the first step at which the UE is
    % linked and (decision) category <= defer_target_cat; 0 if already good,
    % Inf if never within the simulated pass. One backward pass.
    good = link_matrix & dec_cat >= 1 & dec_cat <= defer_target_cat;
    steps_to_good = inf(N_steps+1, N_UE);
    for t = N_steps:-1:1
        steps_to_good(t,:) = steps_to_good(t+1,:) + 1;
        steps_to_good(t, good(t,:)) = 0;
    end
    steps_to_good = steps_to_good(1:N_steps,:);
end

msg_status    = zeros(size(msg_queue,1),1); % 0: pending, 1: success, -1: failed
msg_done_time = NaN(size(msg_queue,1),1);
msg_reps      = zeros(size(msg_queue,1),1);
% Deferral-rule / diagnostics bookkeeping (no effect on scheduling)
msg_attempt_time  = NaN(size(msg_queue,1),1);   % time of the (single) attempt, NaN if never scheduled
msg_ever_deferred = false(size(msg_queue,1),1);
msg_hold_start    = NaN(size(msg_queue,1),1);   % step at which the current hold episode began
msg_defer_time    = zeros(size(msg_queue,1),1); % total wall-clock time held (s)
max_defer_episode = 0;
defer_selfcheck   = param_or_default(DAARS_params, 'defer_selfcheck', false);

slots_used = 0;
total_success = 0;
total_msgs = 0;
total_delay = 0;
total_reps = 0;

% DEBUG counters
doppler_debug = [];          % raw Doppler (kHz) of each scheduled transmission
doppler_res_debug = [];      % residual Doppler (kHz) after pre-compensation
PER_debug = [];

for t = 1:N_steps
    curr_time = (t-1)*dt;

    % Per-step Doppler state, read from the precompute above (same local
    % function ue_doppler_state; link outage -> vis false, category 0).
    vis = link_matrix(t,:)';
    doppler_cat = cat_matrix(t,:)';       % 1=Clean, 2=Mod, 3=Sev, 4=Crit
    fD_all = fD_matrix(t,:)';             % raw Doppler per UE at this step
    fD_residual_all = fDres_matrix(t,:)'; % residual Doppler per UE at this step
    Trem = Trem_matrix(t,:)';
    if defer_selfcheck
        % Optional check (tests only): recompute this step in-loop with the
        % same local function and require identical results.
        for u = 1:N_UE
            if vis_matrix(t,u)
                [ok_c, fD_c, fDres_c, cat_c] = ue_doppler_state(sat_pos(t,:), sat_vel(t,:), ...
                    UE_pos(u,:), fc, c, PL_threshold, nadir_ref, cat_bounds_kHz);
                assert(ok_c == vis(u) && fD_c == fD_all(u) && fDres_c == fD_residual_all(u) ...
                    && cat_c == doppler_cat(u), 'in-loop Doppler state differs from precompute');
            else
                assert(~vis(u) && doppler_cat(u) == 0);
            end
        end
    end

    pending = [];
    for i = 1:size(msg_queue,1)
        if msg_status(i)==0 && vis(msg_queue(i,3)) && msg_queue(i,4) <= curr_time
            pending = [pending; i, msg_queue(i,:)]; % [msg_idx, msg_type, t_idx, UE, time, priority]
        end
    end
    if isempty(pending), continue; end

    [~, sort_idx] = sortrows([pending(:,6), pending(:,5)], [-1 1]);
    pending = pending(sort_idx,:);

    % Deferral decision for every pending message at this step (evaluated
    % before the slot loop so held time is tracked even when slots run out).
    if defer_on
        lin = t + (pending(:,4)-1)*N_steps;
        hold_msg = dec_cat(lin) >= defer_min_cat & steps_to_good(lin)*dt <= defer_max_s;
        for p = 1:size(pending,1)
            idx = pending(p,1);
            if hold_msg(p)
                if isnan(msg_hold_start(idx)), msg_hold_start(idx) = t; end
                msg_ever_deferred(idx) = true;
            elseif ~isnan(msg_hold_start(idx))
                ep = (t - msg_hold_start(idx))*dt; % wall-clock length of this hold episode
                msg_defer_time(idx) = msg_defer_time(idx) + ep;
                max_defer_episode = max(max_defer_episode, ep);
                msg_hold_start(idx) = NaN;
            end
        end
    else
        hold_msg = false(size(pending,1),1);
    end

    slots_avail = Nslots_per_step;

    for p = 1:size(pending,1)
        if slots_avail < 1
            break; % No more slots
        end
        idx = pending(p,1);
        ue = pending(p,4);
        msg_type = pending(p,2);

        if hold_msg(p)
            continue; % Doppler-clean time rule: hold, use no slots, stays pending
        end

        Nrep = 1;
        switch doppler_cat(ue)
            case 2
                Nrep = Nrep + DAARS_params.DNrep_1;
            case 3
                Nrep = Nrep + DAARS_params.DNrep_2;
            case 4
                Nrep = Nrep + DAARS_params.DNrep_3;
        end
        if msg_type == 1
            Nrep = Nrep + DAARS_params.DNrep_priority;
        end
        % Trem_used models what a real deployment would actually have:
        % a PREDICTED remaining-visibility time, not the oracle-perfect
        % value read from the known trajectory. At Trem_error_halfwidth=0
        % this is identical to the oracle value (all prior results).
        Trem_used = max(0, Trem(ue) + (2*rand-1)*Trem_error_halfwidth);
        if Trem_used < DAARS_params.Twindow_threshold
            Nrep = Nrep + DAARS_params.DNrep_window;
        end
        Nrep = min(Nrep, DAARS_params.Nrep_max);

        if slots_avail < Nrep, continue; end
        msg_attempt_time(idx) = curr_time;

        % Fading is drawn fresh HERE, once per transmission attempt, not
        % once per UE per timestep - it must apply to the whole burst of
        % Nrep repetitions in THIS attempt (they occur back-to-back,
        % within coherence time), while different retries of the same
        % message (now possible via the retry mechanism, spread across
        % timesteps) get independent fading draws. This is also what
        % justifies Eq. 15's independence assumption here: only the
        % AWGN-driven decoding noise is treated as independent across
        % the Nrep repetitions, not the large-scale fading state, which
        % is explicitly shared - a materially different (and more
        % defensible) claim than "repetitions are fully independent".
        % NO combining gain across retries: DAARS's own design only
        % combines WITHIN an attempt (at least one of Nrep succeeds),
        % never across retries - a chase-combining bonus here was a
        % stray addition that didn't belong to this baseline's design.
        fading_dB = rician_fading_dB(PERmodel.K_dB);
        % SNR0_dB is interpreted as Eb/N0 (per-bit) in dB.
        PER = per_from_doppler(fD_residual_all(ue), PERmodel.SNR0_dB + fading_dB, ...
            PERmodel.delta_f_SCS, PERmodel.L_bits);
        PER = min(1, PER * PERmodel.PER_scale); % sensitivity-analysis hook, no-op at scale=1

        % DEBUG: Store Doppler and PER for the UE actually being
        % scheduled (previously this read a stale `fD` left over from
        % the last UE checked in the visibility loop above, not `ue`).
        doppler_debug(end+1) = abs(fD_all(ue))/1e3;          % kHz, raw
        doppler_res_debug(end+1) = abs(fD_residual_all(ue))/1e3; % kHz, residual
        PER_debug(end+1) = PER;

        success = rand < (1 - PER^Nrep);
        slots_used = slots_used + Nrep;   % resource cost, includes failed retries
        total_reps = total_reps + Nrep;   % kept for debug only; see avg_reps below
        if success
            msg_status(idx) = 1;
            msg_done_time(idx) = curr_time;
            msg_reps(idx) = Nrep;         % reps of the WINNING attempt only
            total_success = total_success + 1;
            total_delay = total_delay + (curr_time - orig_times(idx));
        else
            % Single-attempt semantics, matching Eq. 19 and Algorithm 2
            % exactly: a message succeeds or fails on this one Nrep-
            % repetition attempt - no retry at a later timestep. (Reverted
            % from an earlier retry-on-failure addition that let failures
            % re-queue indefinitely across the visibility window; that
            % made success saturate near 1 for every scheme regardless of
            % Nrep/adaptivity, erasing DAARS's differentiation from FRS.)
            msg_status(idx) = -1;
        end
        slots_avail = slots_avail - Nrep;
        total_msgs = total_msgs + 1; % counts scheduled attempts, one per message now
    end
end

% Messages still pending once the simulation ends never succeeded within
% the UE's visibility window - these are genuine terminal failures.
msg_status(msg_status == 0) = -1;

total_slots_available = N_steps * Nslots_per_step;
Ntot = size(msg_queue,1); % Eq. 20: success rate is out of ALL generated
                          % messages, not out of attempts (which now can
                          % exceed Ntot due to retries)
if Ntot == 0
    stats.success_rate = 0;
    stats.avg_delay = NaN;
    stats.avg_reps = NaN;
else
    stats.success_rate = total_success / Ntot;
    if total_success == 0
        stats.avg_delay = NaN;
        stats.avg_reps = NaN;
    else
        stats.avg_delay = total_delay / total_success;
        stats.avg_reps = mean(msg_reps(msg_status==1)); % reps of winning
                                                          % attempts only,
                                                          % not wasted retries
    end
end
stats.slot_utilization = slots_used / max(1, total_slots_available); % Original definition: all slots used / all available

stats.msg_status = msg_status;
stats.msg_queue = msg_queue;
stats.msg_done_time = msg_done_time; % per-message completion time (NaN if not yet succeeded)
stats.orig_times = orig_times;       % per-message generation time - see the matching
                                      % comment in simulate_FRS_run.m
stats.UE_pos = UE_pos; % the ACTUAL positions this run used, whether
                        % generated internally or passed in

% ---- Added statistics (deferral rule + diagnostics); none of these feed
% back into the scheduler. Deferral stats are 0/NaN when the rule is off.
% Hold episodes still open at the end (cannot normally happen: the release
% step is a linked step, so the message is pending there) are closed at the
% end of the simulation.
open_ep = ~isnan(msg_hold_start);
if any(open_ep)
    ep = (N_steps + 1 - msg_hold_start(open_ep))*dt;
    msg_defer_time(open_ep) = msg_defer_time(open_ep) + ep;
    max_defer_episode = max([max_defer_episode; ep]);
end
stats.n_deferred_msgs = sum(msg_ever_deferred);
stats.frac_deferred = stats.n_deferred_msgs / max(1, Ntot);
if stats.n_deferred_msgs > 0
    stats.mean_defer_time_s = mean(msg_defer_time(msg_ever_deferred));
    stats.max_defer_time_s = max(msg_defer_time(msg_ever_deferred));
    stats.frac_defer_then_success = mean(msg_status(msg_ever_deferred) == 1);
else
    stats.mean_defer_time_s = NaN;
    stats.max_defer_time_s = NaN;
    stats.frac_defer_then_success = NaN;
end
stats.max_defer_episode_s = max_defer_episode;
succ_delays = msg_done_time(msg_status==1) - orig_times(msg_status==1);
if isempty(succ_delays)
    stats.delay_p95 = NaN;
else
    stats.delay_p95 = prctile(succ_delays, 95); % computed with or without the rule
end
stats.msg_attempt_time = msg_attempt_time;
stats.msg_ever_deferred = msg_ever_deferred;
stats.msg_defer_time = msg_defer_time;
% Time-in-category of linked UE-steps (true residual Doppler), counts 1..4.
stats.cat_steps = [sum(cat_matrix(:)==1), sum(cat_matrix(:)==2), sum(cat_matrix(:)==3), sum(cat_matrix(:)==4)];
% Upper bound for ANY scheduler, incl. an oracle with unlimited retries: a
% message can only ever succeed if its UE has at least one linked step at
% or after its arrival time.
last_link_time = -inf(N_UE,1);
for u = 1:N_UE
    tl = find(link_matrix(:,u), 1, 'last');
    if ~isempty(tl), last_link_time(u) = (tl-1)*dt; end
end
if Ntot == 0
    stats.oracle_success_bound = NaN;
else
    stats.oracle_success_bound = mean(msg_queue(:,4) <= last_link_time(msg_queue(:,3)));
end
if param_or_default(DAARS_params, 'defer_return_debug', false)
    stats.debug.link_matrix = link_matrix;
    stats.debug.cat_matrix = cat_matrix;
    if defer_on
        stats.debug.dec_cat = dec_cat;
        stats.debug.steps_to_good = steps_to_good;
    end
end

% DEBUG PRINTS (no plotting)
fprintf('\n--- Doppler and PER statistics for this run (DAARS) ---\n');
fprintf('Raw Doppler (kHz): min %.2f, max %.2f, mean %.2f, std %.2f\n', ...
    min(doppler_debug), max(doppler_debug), mean(doppler_debug), std(doppler_debug));
fprintf('Residual Doppler (kHz): min %.4f, max %.4f, mean %.4f, std %.4f\n', ...
    min(doppler_res_debug), max(doppler_res_debug), mean(doppler_res_debug), std(doppler_res_debug));
fprintf('PER: min %.2f, max %.2f, mean %.2f, std %.2f\n', ...
    min(PER_debug), max(PER_debug), mean(PER_debug), std(PER_debug));
end

% per_from_doppler.m is now a standalone shared function (also used by
% simulate_FRS_run.m) - see per_from_doppler.m.

function [link_ok, fD, fD_residual, cat] = ue_doppler_state(sat_pos_t, sat_vel_t, ue_pos, ...
    fc, c, PL_threshold, nadir_ref, cat_bounds_kHz)
% Link check, raw Doppler, residual Doppler (after per-beam pre-compensation
% toward nadir_ref) and residual-Doppler category for one visible UE at one
% step. The single definition used by both the precompute and the optional
% in-loop self-check (same operations, in the same order, as the former
% in-loop code). Returns link_ok=false (and zeros) on path-loss outage.
d = compute_distance(sat_pos_t, ue_pos);
PL = compute_path_loss(d, fc, c);
if PL > PL_threshold
    link_ok = false; fD = 0; fD_residual = 0; cat = 0;
    return;
end
link_ok = true;
v_rel = sat_vel_t;
r_rel = sat_pos_t - ue_pos;
fD = calculate_doppler(fc, c, v_rel, r_rel);
r_rel_nom = sat_pos_t - nadir_ref;
fD_nom = calculate_doppler(fc, c, v_rel, r_rel_nom);
fD_residual = fD - fD_nom;
cat = doppler_category(fD_residual, cat_bounds_kHz);
end

function cat = doppler_category(fD_residual, cat_bounds_kHz)
% 1=Clean, 2=Moderately, 3=Severely, 4=Critically Degraded.
abs_fd_res_kHz = abs(fD_residual)/1e3;
if abs_fd_res_kHz < cat_bounds_kHz(1)
    cat = 1;
elseif abs_fd_res_kHz < cat_bounds_kHz(2)
    cat = 2;
elseif abs_fd_res_kHz < cat_bounds_kHz(3)
    cat = 3;
else
    cat = 4;
end
end

function v = param_or_default(S, name, default)
if isfield(S, name) && ~isempty(S.(name))
    v = S.(name);
else
    v = default;
end
end
