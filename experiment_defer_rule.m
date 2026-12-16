% experiment_defer_rule.m
% Evaluates the optional Doppler-clean time (deferral) rule of DAARS against
% FRS (Nrep = 1..5), the Threshold baseline and DAARS without deferral, in
% UE service areas of 100 km (default), 400 km and 800 km side length
% (generate_UE_positions: UEs uniform in an area_size x area_size square
% centred on the beam reference (0,0,Re); same mechanism as
% plot_reps_vs_success_tradeoff_800km.m).
%
% Pairing: in each area and Monte Carlo run mc, the UE positions come from
% rng(mc) and every scheme starts its own simulation from rng(1e5+mc), so all
% schemes see identical UE positions and identical arrival processes (and
% start their fading/success draws from the same state).
%
% Main-paper parameters: 600 s, dt = 0.1 s, 8 slots/step, N_UE = 50,
% paging 1/20 s, registration 1/450 s, PL_threshold = 195 dB, DAARS Table II
% (DNrep_1..3 = 1,2,3, DNrep_priority = 1, Twindow = 30 s, DNrep_window = 1,
% Nrep_max = 5), default PERmodel (Eb/N0 = 8 dB, K = 7 dB), Threshold Nrep_fixed = 2.
%
% Optional variables set before running (batch: matlab -batch "N_MC=20; RUN_TAG='_smoke'; experiment_defer_rule"):
%   N_MC      (default 200)            Monte Carlo runs per area
%   AREA_LIST (default [100 400 800])  areas (km) to SIMULATE in this session; [] = only merge/plot
%   RUN_TAG   (default '')             suffix for all output files (e.g. '_smoke')
% Resume: progress is saved per area after every run to
% experiment_defer_rule_progress_<km>km<tag>.mat (pattern of
% experiment12_duration_sweep.m). When all areas are complete, results are
% merged into experiment_defer_rule<tag>_results.mat, tables are written to
% experiment_defer_rule<tag>_tables.md and figures to experiment_defer_rule<tag>_*.png/.eps.

if ~exist('N_MC','var'), N_MC = 200; end
if ~exist('AREA_LIST','var'), AREA_LIST = [100 400 800]; end
if ~exist('RUN_TAG','var'), RUN_TAG = ''; end
ALL_AREAS_KM = [100 400 800];
LOGFILE = sprintf('experiment_defer_rule%s.log', RUN_TAG);

N_UE = 50; sim_time = 600; dt = 0.1; N_steps = round(sim_time/dt);
Nslots_per_step = 8; PL_threshold = 195; paging_lambda = 1/20; reg_lambda = 1/450;
orb = {2e9,3e8,1200e3,87.9,108*60,10};

Pbase.DNrep_1=1; Pbase.DNrep_2=2; Pbase.DNrep_3=3; Pbase.DNrep_priority=1;
Pbase.Twindow_threshold=30; Pbase.DNrep_window=1; Pbase.Nrep_max=5;

% ---- scheme list ------------------------------------------------------------
sch = struct('name',{},'kind',{},'Nrep',{},'defer_max_s',{},'sigma',{});
for n = 1:5, sch(end+1) = struct('name',sprintf('FRS Nrep=%d',n),'kind','FRS','Nrep',n,'defer_max_s',NaN,'sigma',NaN); end %#ok<SAGROW>
sch(end+1) = struct('name','Threshold','kind','THR','Nrep',2,'defer_max_s',NaN,'sigma',NaN);
for d = [0 10 30 90], sch(end+1) = struct('name',sprintf('DAARS defer=%ds',d),'kind','DAARS','Nrep',NaN,'defer_max_s',d,'sigma',0); end %#ok<SAGROW>
for d = [30 90], sch(end+1) = struct('name',sprintf('DAARS defer=%ds sigma=500Hz',d),'kind','DAARS','Nrep',NaN,'defer_max_s',d,'sigma',500); end %#ok<SAGROW>
NS = numel(sch);
metric_names = {'succ','reps','util','delay','p95','frac_def','mean_def','max_def_ep','max_def_tot','frac_def_succ','oracle'};

% ---- simulate the requested areas -------------------------------------------
for A_km = AREA_LIST
    area_size = A_km*1e3;
    pfile = sprintf('experiment_defer_rule_progress_%dkm%s.mat', A_km, RUN_TAG);
    if isfile(pfile)
        R = load(pfile); R = R.R;
        logline(LOGFILE, sprintf('[%dkm] resuming at mc=%d/%d', A_km, R.mc_done+1, N_MC));
    else
        R.area_km = A_km; R.N_MC = N_MC; R.mc_done = 0; R.schemes = sch;
        for m = 1:numel(metric_names), R.(metric_names{m}) = nan(N_MC, NS); end
        R.cat_steps = nan(N_MC, 4);
        logline(LOGFILE, sprintf('[%dkm] start, N_MC=%d, %d schemes', A_km, N_MC, NS));
    end
    t_area = tic;
    for mc = R.mc_done+1:N_MC
        rng(mc); UE_pos = generate_UE_positions(N_UE, area_size);
        for s = 1:NS
            rng(1e5 + mc);
            switch sch(s).kind
                case 'FRS'
                    st = simulate_FRS_run(sim_time,dt,N_steps,N_UE,area_size,orb{:},1e-3,Nslots_per_step, ...
                        paging_lambda,reg_lambda,sch(s).Nrep,PL_threshold,[],UE_pos);
                    ok = st.msg_status==1; dl = st.msg_done_time(ok) - st.orig_times(ok);
                    st.delay_p95 = pct95(dl);
                case 'THR'
                    st = simulate_ThresholdBased_run(sim_time,dt,N_steps,N_UE,area_size,orb{:},1e-3,Nslots_per_step, ...
                        paging_lambda,reg_lambda,sch(s).Nrep,PL_threshold,[],UE_pos);
                    st.delay_p95 = NaN; % the Threshold simulator does not return per-message completion times
                case 'DAARS'
                    P = Pbase; P.defer_max_s = sch(s).defer_max_s; P.defer_est_sigma_Hz = sch(s).sigma;
                    st = simulate_DAARS_run(sim_time,dt,N_steps,N_UE,area_size,orb{:},1e-3,Nslots_per_step, ...
                        paging_lambda,reg_lambda,P,PL_threshold,[],UE_pos);
            end
            R.succ(mc,s) = st.success_rate; R.reps(mc,s) = st.avg_reps;
            R.util(mc,s) = st.slot_utilization; R.delay(mc,s) = st.avg_delay; R.p95(mc,s) = st.delay_p95;
            if strcmp(sch(s).kind,'DAARS')
                R.frac_def(mc,s) = st.frac_deferred; R.mean_def(mc,s) = st.mean_defer_time_s;
                R.max_def_ep(mc,s) = st.max_defer_episode_s; R.max_def_tot(mc,s) = st.max_defer_time_s;
                R.frac_def_succ(mc,s) = st.frac_defer_then_success; R.oracle(mc,s) = st.oracle_success_bound;
                if sch(s).defer_max_s == 0, R.cat_steps(mc,:) = st.cat_steps; end
            end
        end
        R.oracle(mc,:) = max(R.oracle(mc,:), [], 'omitnan'); % same messages/UEs/link for every scheme
        R.mc_done = mc;
        save(pfile, 'R');
        if mod(mc, 20) == 0 || mc == N_MC
            logline(LOGFILE, sprintf('[%dkm] mc=%d/%d done (%.0f s this session)', A_km, mc, N_MC, toc(t_area)));
        end
    end
end

% ---- merge + analyse once every area is complete -----------------------------
done = true; RA = cell(1, numel(ALL_AREAS_KM));
for k = 1:numel(ALL_AREAS_KM)
    pfile = sprintf('experiment_defer_rule_progress_%dkm%s.mat', ALL_AREAS_KM(k), RUN_TAG);
    if ~isfile(pfile), done = false; break; end
    tmp = load(pfile); RA{k} = tmp.R;
    if RA{k}.mc_done < RA{k}.N_MC, done = false; break; end
end
if ~done
    logline(LOGFILE, 'not all areas complete yet - merge/plot skipped');
    return;
end

ci = @(x) 1.96*std(x,'omitnan')/sqrt(max(1,sum(~isnan(x))));
frs_idx = 1:5; thr_idx = 6; daars_idx = 7:NS; d0_idx = 7;
results = struct();
results.areas_km = ALL_AREAS_KM; results.schemes = sch; results.N_MC = RA{1}.N_MC;
results.raw = RA;
tf = sprintf('experiment_defer_rule%s_tables.md', RUN_TAG);
fid = fopen(tf, 'w');
fprintf(fid, '# Doppler-clean time rule experiment%s (N_MC = %d per area)\n\n', RUN_TAG, RA{1}.N_MC);
fprintf(fid, 'Values are mean +- 95%% CI half-width across Monte Carlo runs (1.96*std/sqrt(n)). Delays in seconds; utilization in %%.\n');
fprintf(fid, 'Gap = scheme success - FRS iso-budget line (linear interpolation of FRS success between the two FRS Nrep settings bracketing the scheme''s average repetitions), computed per run and averaged; in percentage points.\n');
fprintf(fid, 'Gap(util) = same, but interpolating FRS success against FRS slot utilization at the scheme''s slot utilization (supplementary).\n\n');
checks = {};
for k = 1:numel(ALL_AREAS_KM)
    R = RA{k}; A_km = ALL_AREAS_KM(k);
    % per-run gaps
    gap = nan(R.N_MC, NS); gapu = nan(R.N_MC, NS);
    for mc = 1:R.N_MC
        fs = R.succ(mc, frs_idx); fu = R.util(mc, frs_idx);
        for s = [thr_idx daars_idx]
            x = R.reps(mc,s);
            if x >= 1 && x <= 5, gap(mc,s) = R.succ(mc,s) - interp1(1:5, fs, x); end
            xu = R.util(mc,s);
            if all(diff(fu) > 0) && xu >= fu(1) && xu <= fu(end)
                gapu(mc,s) = R.succ(mc,s) - interp1(fu, fs, xu);
            end
        end
    end
    R.gap = gap; R.gap_util = gapu; RA{k} = R;
    fprintf(fid, '## %d km x %d km area\n\n', A_km, A_km);
    fprintf(fid, '| Scheme | Success | Avg reps | Slot util (%%) | Mean delay (s) | p95 delay (s) | Frac. msgs deferred | Mean deferral (s) | Max hold (s) | Deferred->success | Gap to FRS line (pp) | Gap(util) (pp) |\n');
    fprintf(fid, '|---|---|---|---|---|---|---|---|---|---|---|---|\n');
    for s = 1:NS
        f = @(v, sc, fmt) fmt_ci(v(:,s)*sc, ci, fmt);
        fprintf(fid, '| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n', sch(s).name, ...
            f(R.succ,1,'%.4f'), f(R.reps,1,'%.3f'), f(R.util,100,'%.2f'), f(R.delay,1,'%.3f'), f(R.p95,1,'%.3f'), ...
            f(R.frac_def,1,'%.4f'), f(R.mean_def,1,'%.2f'), fmt_max(R.max_def_ep(:,s)), f(R.frac_def_succ,1,'%.3f'), ...
            f(gap,100,'%+.2f'), f(gapu,100,'%+.2f'));
    end
    or = R.oracle(:,1);
    fprintf(fid, '\nUnlimited-retry oracle bound (fraction of messages whose UE has a linked step at/after arrival): %s.\n', fmt_ci(or, ci, '%.4f'));
    n_gap_nan = sum(isnan(gap(:,daars_idx)));
    fprintf(fid, 'Runs with avg reps outside [1,5] (gap undefined), per DAARS scheme: %s; Threshold: %d.\n\n', mat2str(n_gap_nan), sum(isnan(gap(:,thr_idx))));
    cs = R.cat_steps ./ sum(R.cat_steps, 2);
    fprintf(fid, 'Time-in-category of linked (visible, PL <= threshold) UE-steps, true residual Doppler: Clean %s, Moderate %s, Severe %s, Critical %s.\n\n', ...
        fmt_ci(100*cs(:,1),ci,'%.2f%%'), fmt_ci(100*cs(:,2),ci,'%.2f%%'), fmt_ci(100*cs(:,3),ci,'%.2f%%'), fmt_ci(100*cs(:,4),ci,'%.2f%%'));
    % ---- Step 4 sanity checks ----
    dm = [0 10 30 90];
    md = mean(R.delay(:,7:10), 1, 'omitnan');
    checks{end+1} = sprintf('[%dkm] mean delay for defer = 0/10/30/90 s: %s -> non-decreasing: %d', A_km, mat2str(md,5), all(diff(md) >= 0)); %#ok<SAGROW>
    for s = daars_idx
        mx = max(R.max_def_ep(:,s)); mxt = max(R.max_def_tot(:,s));
        if sch(s).defer_max_s > 0
            checks{end+1} = sprintf('[%dkm] %s: max single hold %.2f s, max total hold per msg %.2f s, limit %d s -> within limit: %d', ...
                A_km, sch(s).name, mx, mxt, sch(s).defer_max_s, mx <= sch(s).defer_max_s + 1e-9); %#ok<SAGROW>
        end
    end
    exceed = R.succ > R.oracle + 1e-12;
    checks{end+1} = sprintf('[%dkm] runs where any scheme success exceeds the unlimited-retry oracle bound: %d', A_km, sum(exceed(:))); %#ok<SAGROW>
    fdef = max(R.frac_def(:, 8:10), [], 1);
    checks{end+1} = sprintf('[%dkm] max fraction of messages deferred over runs, oracle defer 10/30/90 s: %s; sigma=500 30/90 s: %s', ...
        A_km, mat2str(fdef,4), mat2str(max(R.frac_def(:,11:12),[],1),4)); %#ok<SAGROW>
    same = all(R.succ(:,8:10) == R.succ(:,7), 'all') && all(R.delay(:,8:10) == R.delay(:,7), 'all') && all(R.reps(:,8:10) == R.reps(:,7), 'all');
    checks{end+1} = sprintf('[%dkm] oracle-deferral DAARS results identical to defer=0 in every run: %d', A_km, same); %#ok<SAGROW>
end
fprintf(fid, '## Sanity checks\n\n');
for k = 1:numel(checks), fprintf(fid, '- %s\n', checks{k}); end
fclose(fid);
results.raw = RA; results.checks = checks; results.metric_names = metric_names;
save(sprintf('experiment_defer_rule%s_results.mat', RUN_TAG), 'results');
logline(LOGFILE, sprintf('merged results saved; tables in %s', tf));
for k = 1:numel(checks), logline(LOGFILE, ['CHECK ' checks{k}]); end

% ---- figures -----------------------------------------------------------------
try
    fig = figure('Renderer','painters','Position',[50 50 1500 450]);
    mk = {'s','d','^','v','o','p','h'};
    for k = 1:numel(ALL_AREAS_KM)
        R = RA{k}; subplot(1,3,k); hold on; grid on;
        m = @(v,s) mean(v(:,s),'omitnan');
        errorbar(1:5, arrayfun(@(s) m(R.succ,s), frs_idx), arrayfun(@(s) ci(R.succ(:,s)), frs_idx), 'r-o','LineWidth',1.5,'MarkerFaceColor','r');
        others = [thr_idx daars_idx]; h = gobjects(0); lab = {'FRS N_{rep}=1..5'};
        for j = 1:numel(others)
            s = others(j);
            h(j) = errorbar(m(R.reps,s), m(R.succ,s), ci(R.succ(:,s)), ci(R.succ(:,s)), ci(R.reps(:,s)), ci(R.reps(:,s)), ...
                mk{j}, 'LineWidth',1.2,'MarkerSize',7); %#ok<SAGROW>
            lab{end+1} = sch(s).name; %#ok<SAGROW>
        end
        xlabel('Average repetitions'); ylabel('Success probability');
        title(sprintf('%d km area (N_{MC}=%d)', ALL_AREAS_KM(k), R.N_MC));
        if k == 1, legend(lab, 'Location','southeast','FontSize',7); end
    end
    drawnow;
    print(fig, sprintf('experiment_defer_rule%s_success_vs_reps', RUN_TAG), '-dpng', '-r150');
    print(fig, sprintf('experiment_defer_rule%s_success_vs_reps', RUN_TAG), '-depsc2');

    fig2 = figure('Renderer','painters','Position',[50 50 1500 450]);
    for k = 1:numel(ALL_AREAS_KM)
        R = RA{k}; subplot(1,3,k); hold on; grid on;
        m = @(v,s) mean(v(:,s),'omitnan');
        plot(arrayfun(@(s) m(R.delay,s), 7:10), arrayfun(@(s) m(R.succ,s), 7:10), 'k-o','LineWidth',1.5,'MarkerFaceColor','k');
        plot(arrayfun(@(s) m(R.delay,s), 11:12), arrayfun(@(s) m(R.succ,s), 11:12), 'b--s','LineWidth',1.5,'MarkerFaceColor','b');
        for s = 7:NS
            text(m(R.delay,s), m(R.succ,s), sprintf('  %ds', sch(s).defer_max_s), 'FontSize',8);
        end
        xlabel('Mean delay (s)'); ylabel('Success probability');
        title(sprintf('DAARS deferral, %d km area', ALL_AREAS_KM(k)));
        if k == 1, legend('oracle Doppler estimate','\sigma = 500 Hz estimate error','Location','southeast'); end
    end
    drawnow;
    print(fig2, sprintf('experiment_defer_rule%s_success_vs_delay', RUN_TAG), '-dpng', '-r150');
    print(fig2, sprintf('experiment_defer_rule%s_success_vs_delay', RUN_TAG), '-depsc2');
    logline(LOGFILE, 'figures saved');
catch ME
    logline(LOGFILE, ['figure export failed (results already saved): ' ME.message]);
end

% ---------------------------------------------------------------------------
function logline(f, s)
fid = fopen(f, 'a'); fprintf(fid, '%s  %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'), s); fclose(fid);
fprintf('%s\n', s);
end
function v = pct95(x)
if isempty(x), v = NaN; else, v = prctile(x, 95); end
end
function s = fmt_ci(x, ci, fmt)
if all(isnan(x)), s = 'n/a'; return; end
s = sprintf([fmt ' +- ' strrep(fmt,'+','')], mean(x,'omitnan'), ci(x));
end
function s = fmt_max(x)
if all(isnan(x)), s = 'n/a'; else, s = sprintf('%.1f', max(x)); end
end
