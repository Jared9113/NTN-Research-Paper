function Q = rr_calibrate_mix(N, base, grid)
% Budget matching on separate seeds: per duration, find n and q so that FRS
% using n+1 repetitions with probability q (else n) consumes the same slots per
% generated message as DAARS. One secant correction after the linear estimate.
durs = [30 60 120 180 300 600 862.1]; im = strcmp(rr_metric_names(),'slots_per_gen');
for i = 1:numel(durs)
    c = rr_defaults(); c.dur = durs(i); if nargin > 2, c.grid = grid; end
    s = rr_scheme('DAARS'); for n = 1:5, s(end+1) = rr_scheme('FRS','N',n); end %#ok<AGROW>
    R = rr_run_group(struct('id','cal','cfg',c,'schemes',s,'aux',struct()), N, base);
    x = mean(R.V(:,:,im),1); D = x(1); f = x(2:6);
    n = find(f <= D, 1, 'last'); if isempty(n) || n == 5, error('cal:range','DAARS budget outside FRS 1..5'); end
    q0 = (D-f(n))/(f(n+1)-f(n));
    R = rr_run_group(struct('id','cal','cfg',c,'schemes',rr_scheme('MIX','N',n,'q',q0),'aux',struct()), N, base);
    q1 = min(1, max(0, q0 + (D - mean(R.V(:,1,im)))/(f(n+1)-f(n))));
    Q(i) = struct('dur',durs(i),'n',n,'q',q1,'q_linear',q0,'DAARS_slots',D,'FRS_slots',f, ...
        'q34',(D-f(3))/(f(4)-f(3)),'N_cal',N,'base_cal',base); %#ok<AGROW>
end
end
