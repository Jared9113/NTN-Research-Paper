% Exact check of the rerun_v1 simulator against the ORIGINAL simulate_*_run.m.
% Originals are called unmodified; only their random inputs are replaced (by
% shadow functions) with the same constants fed to the new code. Every message
% must get the same outcome, and utilisation, delay, repetitions must agree.
here = fileparts(mfilename('fullpath')); rrdir = fileparts(here); repo = fileparts(rrdir);
addpath(repo); addpath(rrdir); addpath(fullfile(here,'shadow'));
warning('off','MATLAB:dispatcher:nameConflict');
global SH_U SH_G SH_Q
f = linspace(-8e3,8e3,4001); e = 0;
for i = 1:numel(f), e = max(e, abs(rr_per(f(i),7.3,15e3,100)-per_from_doppler(f(i),7.3,15e3,100))); end
fprintf('PER mapping: max abs difference %.3g\n', e); assert(e < 1e-12);
nfail = 0; ntest = 0; pf = {'FAIL','PASS'};
%       dur  area  lam_p  lam_r   g    u    seed
cases = [ 30  100  1/20  1/450    0   0.5   1
          60  100  1/20  1/450   -2   0.5   2
         600  100  1/20  1/450   -1   0.7   3
         600  400  1/20  1/450    0   0.5   4
         600  800  1/20  1/450    0   0.3   5
         862.1 100 1/20  1/450   -1   0.5   6
          60  100  1/2   1/300   -1   0.5   7
         120  800  1/2   1/300    0   0.5   8];
for c = 1:size(cases,1)
    cfg = rr_defaults(); cfg.tie = 'original'; cfg.dur = cases(c,1); cfg.area = cases(c,2)*1e3; cfg.lam_p = cases(c,3); cfg.lam_r = cases(c,4);
    SH_G = cases(c,5); SH_U = cases(c,6);
    scn = rr_scenario(cfg, 777, cases(c,7)); geo = rr_geometry(cfg, scn.UE_pos); M = scn.M;
    SH_Q = [scn.type, ones(M,1), scn.ue, scn.torig, scn.prio];
    T = geo.T; dt = cfg.dt;
    A = {cfg.dur,dt,T,cfg.N_UE,cfg.area,cfg.fc,cfg.c,cfg.alt,cfg.incl,cfg.period,cfg.elmin,1e-3,cfg.nslots,cfg.lam_p,cfg.lam_r};
    P = struct('DNrep_1',1,'DNrep_2',2,'DNrep_3',3,'DNrep_priority',1,'Twindow_threshold',30,'DNrep_window',1,'Nrep_max',5);
    Z = struct('elev_bounds_deg',[20 40],'Nrep_by_zone',[3 2 1]);
    L = {}; 
    for n = [2 3 5], L(end+1,:) = {sprintf('FRS%d',n), rr_scheme('FRS','N',n), @() simulate_FRS_run(A{:},n,cfg.PLth,[],scn.UE_pos)}; end %#ok<SAGROW>
    L(end+1,:) = {'THR', rr_scheme('THR'), @() simulate_ThresholdBased_run(A{:},2,cfg.PLth,[],scn.UE_pos)}; %#ok<SAGROW>
    L(end+1,:) = {'ZONE', rr_scheme('ZONE'), @() simulate_ZoneBased_run(A{:},Z,cfg.PLth,[],scn.UE_pos)}; %#ok<SAGROW>
    L(end+1,:) = {'DAARS', rr_scheme('DAARS'), @() simulate_DAARS_run(A{:},P,cfg.PLth,[],scn.UE_pos)}; %#ok<SAGROW>
    for hs = [10 90]
        P2 = P; P2.defer_max_s = hs;
        L(end+1,:) = {sprintf('DAARS h%d',hs), rr_scheme('DAARS','hold_s',hs), @() simulate_DAARS_run(A{:},P2,cfg.PLth,[],scn.UE_pos)}; %#ok<SAGROW>
    end
    P3 = P; P3.defer_max_s = 90; P3.defer_est_sigma_Hz = 500; P3.defer_rng_seed = 4242;
    L(end+1,:) = {'DAARS h90 s500', rr_scheme('DAARS','hold_s',90,'hold_sigma',500), @() simulate_DAARS_run(A{:},P3,cfg.PLth,[],scn.UE_pos)}; %#ok<SAGROW>
    if cfg.area == 100e3 && cfg.lam_p < 0.1
        L(end+1,:) = {'HARQ', rr_scheme('HARQ'), @() simulate_HARQ_run(A{:},cfg.PLth,[],scn.UE_pos)}; %#ok<SAGROW>
    end
    scn.hold_noise = randn(RandStream('mt19937ar','Seed',4242), T, cfg.N_UE);
    % X chosen so that the Rician gain is exactly SH_G dB
    K = 10^(cfg.phy.K_dB/10); x0 = (10^(SH_G/20) - sqrt(K/(K+1)))/sqrt(1/(K+1));
    Amax = cfg.Amax; if size(L,1) == 10, Amax = T; end
    scn.X = x0*ones(M, Amax); scn.uh = SH_U*ones(M, Amax);
    for j = 1:size(L,1)
        [~, o] = evalc('L{j,3}();');
        s = L{j,2}; s.name = L{j,1};
        [~, S] = rr_run_scheme(cfg, scn, geo, s);
        if strcmp(s.kind,'HARQ'), ok = S.ok; nr = S.rounds;
        else, ok = ~isnan(S.step) & SH_U < 1 - S.PER.^S.nrep; nr = S.nrep; end
        d = geo.tgrid(S.step(ok)) - scn.torig(ok);
        e1 = sum(ok ~= (o.msg_status == 1));
        e2 = abs(sum(nr)/(T*cfg.nslots) - o.slot_utilization);
        e3 = abs(mean(d) - o.avg_delay); e4 = abs(mean(nr(ok)) - o.avg_reps);
        e5 = 0;
        if isfield(o,'msg_attempt_time')
            x = nan(M,1); kk = ~isnan(S.step); x(kk) = geo.tgrid(S.step(kk));
            e5 = sum(~(x == o.msg_attempt_time | (isnan(x) & isnan(o.msg_attempt_time))));
            e5 = e5 + sum(S.held ~= o.msg_ever_deferred);
        end
        pass = e1 == 0 && e2 < 1e-12 && e3 < 1e-9 && e4 < 1e-12 && e5 == 0;
        ntest = ntest+1; nfail = nfail + ~pass;
        fprintf('case %d (%gs,%gkm,M=%d) %-15s outcomes differ %d | util %.1e delay %.1e reps %.1e | attempts/holds differ %d | %s\n', ...
            c, cfg.dur, cfg.area/1e3, M, s.name, e1, e2, e3, e4, e5, pf{1+pass});
    end
end
fprintf('EQUIVALENCE: %d tests, %d failed\n', ntest, nfail); assert(nfail == 0);
