function s = rr_paired(RA, a, RB, b, metric)
% Per-run paired difference a - b: mean, 95% half-width, t, two-sided p.
m = strcmp(rr_metric_names(), metric);
ia = strcmp(RA.names,a); ib = strcmp(RB.names,b);
if sum(ia) ~= 1 || sum(ib) ~= 1 || RA.base ~= RB.base || RA.N ~= RB.N, error('rr_paired:match','cannot pair %s / %s', a, b); end
d = RA.V(:,ia,m) - RB.V(:,ib,m); d = d(~isnan(d)); n = numel(d);
s.a = a; s.b = b; s.metric = metric; s.n = n; s.diff = mean(d); s.sd = std(d); s.ci = 1.96*s.sd/sqrt(n);
s.t = s.diff/(s.sd/sqrt(n)); if s.sd == 0 || n < 2, s.t = 0; end
s.p = betainc((n-1)/((n-1)+s.t^2), (n-1)/2, 0.5); s.p_holm = NaN;
end
