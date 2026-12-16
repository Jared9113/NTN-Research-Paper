% Paired differences vs DAARS defer=0 (same runs), mean +- 95% CI; success in pp, delay in s.
S = load('C:/Users/Hp/Documents/NTN_LEO_Simulation/experiment_defer_rule_results.mat'); r = S.results;
for k = 1:3
    R = r.raw{k};
    for s = 8:12
        d = 100*(R.succ(:,s) - R.succ(:,7)); dd = R.delay(:,s) - R.delay(:,7); du = 100*(R.util(:,s) - R.util(:,7));
        fprintf('PAIRED | %d km | %s | %+.2f +- %.2f | %+.3f +- %.3f | %+.2f +- %.2f |\n', r.areas_km(k), r.schemes(s).name, ...
            mean(d), 1.96*std(d)/sqrt(numel(d)), mean(dd), 1.96*std(dd)/sqrt(numel(dd)), mean(du), 1.96*std(du)/sqrt(numel(du)));
    end
end
