function make_before_after(outfile)
% make_before_after.m - builds the before/after markdown tables for
% PER_FIX_REPORT.md. OLD values come from results_before_per_fix/*.mat or,
% for scripts that never saved a .mat, from the old logs (source cited per
% table). NEW values come from the rerun .mat files in the repo root or from
% rerun_logs/ws/<script>_ws.mat (the script's own workspace after it ran).
if nargin < 1, outfile = 'rerun_logs/before_after_tables.md'; end
OLD = 'results_before_per_fix/'; WS = 'rerun_logs/ws/';
fid = fopen(outfile, 'w'); c = onCleanup(@() fclose(fid));
P = @(varargin) fprintf(fid, varargin{:});
ci = @(x) 1.96*std(x,'omitnan')/sqrt(sum(~isnan(x)));

%% 1. Main six-scheme comparison
P('### 1. Main six-scheme comparison (comprehensive_baseline_comparison.m, N_MC=200, 600 s)\n\n');
o = load([OLD 'comprehensive_baseline_results3.mat']); n = loadif('comprehensive_baseline_results3.mat');
if isempty(n), P('NOT RUN\n\n'); else
P('| Scheme | Metric | Old | New | New-Old |\n|---|---|---|---|---|\n');
for k = 1:numel(o.names)
    rows = { 'success (mean)', mean(o.succ_all(:,k)), mean(n.succ_all(:,k)), '%.4f';
             'success std', std(o.succ_all(:,k)), std(n.succ_all(:,k)), '%.4f';
             'success 95% CI half-width', ci(o.succ_all(:,k)), ci(n.succ_all(:,k)), '%.4f';
             'avg delay (s)', mean(o.delay_all(:,k),'omitnan'), mean(n.delay_all(:,k),'omitnan'), '%.4f';
             'avg delay std', std(o.delay_all(:,k),'omitnan'), std(n.delay_all(:,k),'omitnan'), '%.4f';
             'avg delay 95% CI', ci(o.delay_all(:,k)), ci(n.delay_all(:,k)), '%.4f';
             'avg repetitions', mean(o.reps_all(:,k),'omitnan'), mean(n.reps_all(:,k),'omitnan'), '%.4f';
             'avg repetitions std', std(o.reps_all(:,k),'omitnan'), std(n.reps_all(:,k),'omitnan'), '%.4f';
             'slot utilization (%)', 100*mean(o.util_all(:,k)), 100*mean(n.util_all(:,k)), '%.3f';
             'slot utilization std (%)', 100*std(o.util_all(:,k)), 100*std(n.util_all(:,k)), '%.3f';
             'resource efficiency (success/avg reps)', mean(o.succ_all(:,k))/mean(o.reps_all(:,k),'omitnan'), mean(n.succ_all(:,k))/mean(n.reps_all(:,k),'omitnan'), '%.4f'};
    for r = 1:size(rows,1)
        f = rows{r,4};
        P(['| %s | %s | ' f ' | ' f ' | %+' f(2:end) ' |\n'], o.names{k}, rows{r,1}, rows{r,2}, rows{r,3}, rows{r,3}-rows{r,2});
    end
end
P('\n');
end

%% 2. Duration sweep
P('### 2. Duration sweep (experiment12_duration_sweep.m, N_MC=200 per cell)\n\n');
o = load([OLD 'experiment12_duration_sweep_results.mat']); n = loadif('experiment12_duration_sweep_results.mat');
if isempty(n), P('NOT RUN\n\n'); else
P('| Duration (s) | Scheme | Success old | Success new | diff | Succ std old | Succ std new | Delay old | Delay new | diff | Reps old | Reps new | diff | Util%% old | Util%% new | diff | Eff. old | Eff. new |\n');
P('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n');
for d = 1:numel(o.durations)
    for s = 1:numel(o.scheme_names)
        so = squeeze(o.succ_all(d,s,:)); sn = squeeze(n.succ_all(d,s,:));
        dO = squeeze(o.delay_all(d,s,:)); dN = squeeze(n.delay_all(d,s,:));
        rO = squeeze(o.reps_all(d,s,:)); rN = squeeze(n.reps_all(d,s,:));
        uO = squeeze(o.util_all(d,s,:)); uN = squeeze(n.util_all(d,s,:));
        P('| %.1f | %s | %.4f | %.4f | %+.4f | %.4f | %.4f | %.4f | %.4f | %+.4f | %.4f | %.4f | %+.4f | %.3f | %.3f | %+.3f | %.4f | %.4f |\n', ...
            o.durations(d), o.scheme_names{s}, mean(so), mean(sn), mean(sn)-mean(so), std(so), std(sn), ...
            mean(dO,'omitnan'), mean(dN,'omitnan'), mean(dN,'omitnan')-mean(dO,'omitnan'), ...
            mean(rO,'omitnan'), mean(rN,'omitnan'), mean(rN,'omitnan')-mean(rO,'omitnan'), ...
            100*mean(uO), 100*mean(uN), 100*(mean(uN)-mean(uO)), ...
            mean(so)/mean(rO,'omitnan'), mean(sn)/mean(rN,'omitnan'));
    end
end
P('\n');
end

%% 3. Trem error sweeps
for v = {{'600 s','experiment3_trem_error_results.mat','experiment3_trem_error_sweep.m'}, ...
         {'30 s','experiment3_trem_error_30s_results.mat','experiment3_trem_error_sweep_30s.m'}}
    v = v{1}; %#ok<FXSET>
    P('### 3. Trem-error sweep, %s pass (%s, DAARS only, N_MC=200)\n\n', v{1}, v{3});
    o = load([OLD v{2}]); n = loadif(v{2});
    if isempty(n), P('NOT RUN\n\n'); continue; end
    P('| Trem error +-(s) | Succ old | Succ new | diff | Succ std old | Succ std new | Delay old | Delay new | diff | Reps old | Reps new | diff | Reps std old | Reps std new |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n');
    for k = 1:numel(o.error_levels)
        P('| %d | %.4f | %.4f | %+.4f | %.4f | %.4f | %.4f | %.4f | %+.4f | %.4f | %.4f | %+.4f | %.4f | %.4f |\n', o.error_levels(k), ...
            o.succ(k), n.succ(k), n.succ(k)-o.succ(k), o.succ_std(k), n.succ_std(k), ...
            o.delay(k), n.delay(k), n.delay(k)-o.delay(k), o.reps(k), n.reps(k), n.reps(k)-o.reps(k), o.reps_std(k), n.reps_std(k));
    end
    P('\nSlot utilization is not computed by this script.\n\n');
end

%% 4. PER-scale sensitivity
for v = {{'200','per_sensitivity_200_results.mat','per_sensitivity_analysis_200.m'}, {'30','per_sensitivity_results.mat','per_sensitivity_analysis.m'}}
    v = v{1}; %#ok<FXSET>
    P('### 4. PER-scale sensitivity (%s, N_MC=%s)\n\n', v{3}, v{1});
    o = load([OLD v{2}]); n = loadif(v{2});
    if isempty(n), P('NOT RUN\n\n'); continue; end
    P('| Scale | Scheme | Succ old | Succ new | diff | Succ std old | Succ std new | Delay old | Delay new | diff |\n|---|---|---|---|---|---|---|---|---|---|\n');
    for k = 1:numel(o.results)
        for sch = {'FRS','DAARS'}
            s = sch{1};
            a = o.results(k); b = n.results(k);
            P('| %s | %s | %.4f | %.4f | %+.4f | %.4f | %.4f | %.4f | %.4f | %+.4f |\n', a.label, s, ...
                a.(['succ_' s '_mean']), b.(['succ_' s '_mean']), b.(['succ_' s '_mean'])-a.(['succ_' s '_mean']), ...
                a.(['succ_' s '_std']), b.(['succ_' s '_std']), ...
                a.(['delay_' s '_mean']), b.(['delay_' s '_mean']), b.(['delay_' s '_mean'])-a.(['delay_' s '_mean']));
        end
    end
    P('\nFRS here is Nrep=2. Repetitions/utilization are not computed by this script.\n\n');
end

%% 5. Correlated fading
P('### 5. Correlated-fading table (correlated_fading_experiment.m + correlated_fading_rho1_experiment.m, 20000 trials per cell)\n\n');
o1 = load([OLD 'correlated_fading_results.mat']); o2 = load([OLD 'correlated_fading_rho1_results.mat']);
o = [o1.results, o2.results];
n1 = loadif('correlated_fading_results.mat'); n2 = loadif('correlated_fading_rho1_results.mat');
if isempty(n1) || isempty(n2), P('NOT RUN (one or both scripts)\n\n'); else
n = [n1.results, n2.results];
P('| fD (kHz) | Nrep | rho | PER_nominal old | new | P_theory (Eq.19, analytical) old | new | P_empirical old | new | diff | 95%% CI new | gap (theory-emp) old | new |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|\n');
key = @(r) sprintf('%.2f_%d_%.2f', r.fD_kHz, r.Nrep, r.rho);
ko = arrayfun(key, o, 'UniformOutput', false); kn = arrayfun(key, n, 'UniformOutput', false);
[~, ord] = sortrows([[n.fD_kHz]' [n.Nrep]' [n.rho]']);
for j = ord'
    b = n(j); i = find(strcmp(ko, kn{j}));
    if isempty(i), a = struct('PER_nominal',NaN,'P_theory',NaN,'P_empirical',NaN,'gap',NaN); else, a = o(i); end
    P('| %.1f | %d | %.2f | %.4f | %.4f | %.4f | %.4f | %.4f | %.4f | %+.4f | %.4f | %.4f | %.4f |\n', b.fD_kHz, b.Nrep, b.rho, ...
        a.PER_nominal, b.PER_nominal, a.P_theory, b.P_theory, a.P_empirical, b.P_empirical, b.P_empirical-a.P_empirical, ...
        b.P_empirical_ci95, a.gap, b.gap);
end
P('\n');
end

%% 6. Ablation
P('### 6. Ablation (plot_ablation_study_200.m, N_MC=200)\n\n');
o = load([OLD 'ablation_study_200_results.mat']); n = loadif('ablation_study_200_results.mat');
P('Old values: ablation_study_200_results.mat as reconstructed by ablation_200_makeplot.m from run_200_batch.log.\n\n');
if isempty(n), P('NOT RUN\n\n'); else
P('| Variant | Succ old | Succ new | diff | 95%% CI old | 95%% CI new | Delay old | Delay new | diff | Reps old | Reps new | diff | Eff. old | Eff. new |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n');
for k = 1:numel(o.results)
    a = o.results(k); b = n.results(k);
    P('| %s | %.4f | %.4f | %+.4f | %.4f | %.4f | %.4f | %.4f | %+.4f | %.4f | %.4f | %+.4f | %.4f | %.4f |\n', a.name, a.success, b.success, b.success-a.success, ...
        a.success_ci, b.success_ci, a.delay, b.delay, b.delay-a.delay, a.reps, b.reps, b.reps-a.reps, a.success/a.reps, b.success/b.reps);
end
P('\n');
end
P('#### 6b. Ablation, N_MC=100 (plot_ablation_study.m)\n\nOld values: full_corrected_batch.log.\n\n');
oldA = {'FRS (no adaptation)',0.8562,0.0017,0.0500,2.0000; 'Doppler-only',0.8605,0.0019,0.0500,2.1347; ...
        'Doppler+Priority',0.8599,0.0016,0.0501,2.1326; 'Full DAARS',0.8603,0.0015,0.0502,2.1888};
w = loadif([WS 'plot_ablation_study_ws.mat']);
if isempty(w), P('NOT RUN\n\n'); else
P('| Variant | Succ old | Succ new | diff | 95%% CI new | Delay old | Delay new | Reps old | Reps new | diff |\n|---|---|---|---|---|---|---|---|---|---|\n');
for k = 1:4
    b = w.results(k);
    P('| %s | %.4f | %.4f | %+.4f | %.4f | %.4f | %.4f | %.4f | %.4f | %+.4f |\n', oldA{k,1}, oldA{k,2}, b.success, b.success-oldA{k,2}, b.success_ci, oldA{k,4}, b.delay, oldA{k,5}, b.reps, b.reps-oldA{k,5});
end
P('\n');
end

%% 7. Repetitions vs success trade-off
P('### 7. Repetitions-vs-success trade-off\n\n#### 7a. plot_reps_vs_success_tradeoff_200.m (N_MC=200)\n\n');
o = load([OLD 'tradeoff_200_results.mat']); n = loadif('tradeoff_200_results.mat');
if isempty(n), P('NOT RUN\n\n'); else, tradeoff_table(P, o.FRS_reps, o.success_FRS, n.success_FRS, o.Nrep_vals, o.avg_reps_DAARS, n.avg_reps_DAARS, o.success_DAARS, n.success_DAARS); end
P('#### 7b. plot_reps_vs_success_tradeoff.m (N_MC=100). Old values: full_corrected_batch.log\n\n');
w = loadif([WS 'plot_reps_vs_success_tradeoff_ws.mat']);
if isempty(w), P('NOT RUN\n\n'); else
tradeoff_table(P, [2 3 4 5], [0.8562 0.8834 0.8970 0.9054], w.success_FRS, 2:8, ...
    [1.9693 2.1910 2.1905 2.1893 2.1895 2.1894 2.1788], w.avg_reps_DAARS, ...
    [0.8554 0.8611 0.8622 0.8612 0.8614 0.8607 0.8621], w.success_DAARS); end
P('#### 7c. plot_reps_vs_success_tradeoff_800km.m (N_MC=20, 800 km area). Old values: hard-coded in replot_800km_tradeoff.m (recovered from an earlier run log)\n\n');
w = loadif([WS 'plot_reps_vs_success_tradeoff_800km_ws.mat']);
if isempty(w), P('NOT RUN\n\n'); else
tradeoff_table(P, [2 3], [0.6841 0.6420], w.success_FRS, 2:8, [1.9969 2.7467 3.1771 3.2562 3.2653 3.2602 3.2773], w.avg_reps_DAARS, ...
    [0.6852 0.6624 0.6402 0.6118 0.6242 0.6371 0.6205], w.success_DAARS); end

%% 8. Delay CDF
P('### 8. Delay-CDF summary\n\n#### 8a. delay_cdf_200mc.m (pooled per-message registration delays, N_MC=200)\n\n');
o = load([OLD 'delay_cdf_200mc_results.mat']); n = loadif('delay_cdf_200mc_results.mat');
if isempty(n), P('NOT RUN\n\n'); else
P('| Scheme | Statistic | Old | New | diff |\n|---|---|---|---|---|\n');
for s = {'FRS','DAARS'}
    x = o.([s{1} '_reg_delays']); y = n.([s{1} '_reg_delays']);
    st = {'n (successful registrations)', numel(x), numel(y); 'mean (s)', mean(x), mean(y); 'std (s)', std(x), std(y); ...
          'median (s)', median(x), median(y); 'p95 (s)', prctile(x,95), prctile(y,95); 'max (s)', max(x), max(y); ...
          'success rate (mean over MC)', mean(o.(['succ_' s{1}])), mean(n.(['succ_' s{1}]))};
    for r = 1:size(st,1), P('| %s | %s | %.5g | %.5g | %+.5g |\n', s{1}, st{r,1}, st{r,2}, st{r,3}, st{r,3}-st{r,2}); end
end
P('\nFRS here is Nrep=2.\n\n');
end
P('#### 8b. plot_delay_CDF_avg.m (per-run average delays, N_MC=200). Old values: full_corrected_batch.log\n\n');
w = loadif([WS 'plot_delay_CDF_avg_ws.mat']);
if isempty(w), P('NOT RUN\n\n'); else
P('| Scheme | Old mean | New mean | diff | New median | New p95 | New 95%% CI |\n|---|---|---|---|---|---|---|\n');
P('| FRS | 0.0500 | %.4f | %+.4f | %.4f | %.4f | %.4f |\n', mean(w.FRS_delay), mean(w.FRS_delay)-0.0500, median(w.FRS_delay), prctile(w.FRS_delay,95), ci(w.FRS_delay));
P('| DAARS | 0.0501 | %.4f | %+.4f | %.4f | %.4f | %.4f |\n\n', mean(w.DAARS_delay), mean(w.DAARS_delay)-0.0501, median(w.DAARS_delay), prctile(w.DAARS_delay,95), ci(w.DAARS_delay));
end

%% 9. Slot utilization vs traffic
P('### 9. Slot utilization vs traffic\n\n#### 9a. plot_slot_utilization_vs_traffic_200.m (N_MC=200)\n\n');
o = load([OLD 'slot_util_200_results.mat']); n = loadif('slot_util_200_results.mat');
if isempty(n), P('NOT RUN\n\n'); else
slot_table(P, o.traffic_rates, o.FRS_util, n.FRS_util, o.FRS_util_ci, n.FRS_util_ci, o.FRS_succ, n.FRS_succ, o.DAARS_util, n.DAARS_util, o.DAARS_util_ci, n.DAARS_util_ci, o.DAARS_succ, n.DAARS_succ); end
P('#### 9b. plot_slot_utilization_vs_traffic.m (N_MC=8). Old values: full_corrected_batch.log (3 decimals as printed)\n\n');
w = loadif([WS 'plot_slot_utilization_vs_traffic_ws.mat']);
if isempty(w), P('NOT RUN\n\n'); else
oF = [0.025 0.111 0.198 0.285 0.371 0.458 0.544 0.630]; oFc = [0.0008 0.0022 0.0016 0.0016 0.0043 0.0040 0.0034 0.0032];
oFs = [0.868 0.854 0.859 0.855 0.858 0.856 0.856 0.859];
oD = [0.025 0.121 0.217 0.315 0.407 0.507 0.591 0.690]; oDc = [0.0011 0.0020 0.0037 0.0038 0.0061 0.0053 0.0049 0.0089];
oDs = [0.851 0.862 0.861 0.864 0.864 0.862 0.860 0.855];
slot_table(P, w.traffic_rates, oF, w.FRS_util, oFc, w.FRS_util_ci, oFs, w.FRS_succ, oD, w.DAARS_util, oDc, w.DAARS_util_ci, oDs, w.DAARS_succ); end

%% 10. Pass duration
for v = {{'plot_success_vs_pass_duration_final.m','pass_duration_final_results.mat','200'}, ...
         {'plot_success_vs_pass_duration_shortend.m','pass_duration_shortend_results.mat','100'}, ...
         {'plot_success_vs_pass_duration.m','pass_duration_results.mat','20'}}
    v = v{1}; %#ok<FXSET>
    P('### 10. Success vs pass duration (%s, N_MC=%s)\n\n', v{1}, v{3});
    o = load([OLD v{2}]); n = loadif(v{2});
    if isempty(n), P('NOT RUN\n\n'); continue; end
    P('| Pass (s) | FRS2 old | FRS2 new | diff | FRS3 old | FRS3 new | diff | DAARS old | DAARS new | diff | std new (FRS2/FRS3/DAARS) |\n|---|---|---|---|---|---|---|---|---|---|---|\n');
    for k = 1:numel(o.pass_durations)
        P('| %d | %.4f | %.4f | %+.4f | %.4f | %.4f | %+.4f | %.4f | %.4f | %+.4f | %.4f / %.4f / %.4f |\n', o.pass_durations(k), ...
            o.succ_FRS2(k), n.succ_FRS2(k), n.succ_FRS2(k)-o.succ_FRS2(k), o.succ_FRS3(k), n.succ_FRS3(k), n.succ_FRS3(k)-o.succ_FRS3(k), ...
            o.succ_DAARS(k), n.succ_DAARS(k), n.succ_DAARS(k)-o.succ_DAARS(k), n.std_FRS2(k), n.std_FRS3(k), n.std_DAARS(k));
    end
    P('\n');
end

%% 11. Paging success vs UE position
P('### 11. Paging success, centre vs edge UEs (plot_paging_success_vs_UE_position.m, N_MC=200). Old values: full_corrected_batch.log\n\n');
w = loadif([WS 'plot_paging_success_vs_UE_position_ws.mat']);
if isempty(w), P('NOT RUN\n\n'); else
od = [0.8460 0.8556; 0.8466 0.8620]; lab = {'FRS','DAARS'}; pos = {'centre','edge'};
P('| Scheme | UEs | Old | New | diff | New 95%% CI |\n|---|---|---|---|---|---|\n');
for i = 1:2, for j = 1:2
    P('| %s | %s | %.4f | %.4f | %+.4f | %.4f |\n', lab{i}, pos{j}, od(i,j), w.data(i,j), w.data(i,j)-od(i,j), w.data_ci(i,j));
end, end
P('\n');
end

%% 12. Older 4-scheme baseline figure
P('### 12. Older 4-scheme baseline (plot_baseline_comparison.m, N_MC=100). Old values: full_corrected_batch.log\n\n');
w = loadif([WS 'plot_baseline_comparison_ws.mat']);
if isempty(w), P('NOT RUN\n\n'); else
os = [0.8562 0.8421 0.9998 0.8608]; od = [0.0500 0.0501 0.0769 0.0500];
P('| Scheme | Succ old | Succ new | diff | 95%% CI new | Delay old | Delay new | diff |\n|---|---|---|---|---|---|---|---|\n');
for k = 1:4
    P('| %s | %.4f | %.4f | %+.4f | %.4f | %.4f | %.4f | %+.4f |\n', w.names{k}, os(k), w.succ(k), w.succ(k)-os(k), w.succ_ci(k), od(k), w.delay(k), w.delay(k)-od(k));
end
P('\n');
end
fprintf('wrote %s\n', outfile);
end

function s = loadif(f)
if isfile(f), s = load(f); else, s = []; end
end

function tradeoff_table(P, fr, fo, fn, nv, ro, rn, so, sn)
P('| Scheme | Setting | Avg reps old | Avg reps new | diff | Success old | Success new | diff | Eff. old | Eff. new |\n|---|---|---|---|---|---|---|---|---|---|\n');
for k = 1:numel(fr)
    P('| FRS | Nrep=%d | %d | %d | 0 | %.4f | %.4f | %+.4f | %.4f | %.4f |\n', fr(k), fr(k), fr(k), fo(k), fn(k), fn(k)-fo(k), fo(k)/fr(k), fn(k)/fr(k));
end
for k = 1:numel(nv)
    P('| DAARS | Nrep_max=%d | %.4f | %.4f | %+.4f | %.4f | %.4f | %+.4f | %.4f | %.4f |\n', nv(k), ro(k), rn(k), rn(k)-ro(k), so(k), sn(k), sn(k)-so(k), so(k)/ro(k), sn(k)/rn(k));
end
P('\n');
end

function slot_table(P, tr, Fo, Fn, Foc, Fnc, Fso, Fsn, Do, Dn, Doc, Dnc, Dso, Dsn)
P('| Rate (/UE/min) | FRS util%% old | new | diff | 95%% CI new | FRS succ old | new | diff | DAARS util%% old | new | diff | 95%% CI new | DAARS succ old | new | diff |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n');
for k = 1:numel(tr)
    P('| %.3f | %.2f | %.2f | %+.2f | %.2f | %.4f | %.4f | %+.4f | %.2f | %.2f | %+.2f | %.2f | %.4f | %.4f | %+.4f |\n', tr(k)*60, ...
        100*Fo(k), 100*Fn(k), 100*(Fn(k)-Fo(k)), 100*Fnc(k), Fso(k), Fsn(k), Fsn(k)-Fso(k), ...
        100*Do(k), 100*Dn(k), 100*(Dn(k)-Do(k)), 100*Dnc(k), Dso(k), Dsn(k), Dsn(k)-Dso(k));
end
P('\n');
end
