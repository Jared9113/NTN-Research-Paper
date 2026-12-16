function scn = rr_scenario(cfg, base, r)
% All random inputs of Monte Carlo run r, drawn once and indexed by message
% (and attempt / repetition), so that every scheme reads identical values.
st = rr_stream('layout', base, r);
xy = cfg.area * (rand(st, cfg.N_UE, 2) - 0.5);
scn.UE_pos = [xy, sqrt(cfg.Re^2 - sum(xy.^2,2))];

% Poisson arrivals: same construction and order as generate_control_requests.m
T = round(cfg.dur/cfg.dt);  simt = T*cfg.dt;
st = rr_stream('arrivals', base, r);
cap = ceil(3*cfg.N_UE*simt*(cfg.lam_p+cfg.lam_r)) + 1000;
type = zeros(cap,1); ue = zeros(cap,1); torig = zeros(cap,1); M = 0;
lam = [cfg.lam_p cfg.lam_r];
for u = 1:cfg.N_UE
    for k = 1:2
        t = -log(rand(st))/lam(k);
        while t <= simt
            M = M+1; type(M) = k; ue(M) = u; torig(M) = t;
            t = t - log(rand(st))/lam(k);
        end
    end
end
scn.type = type(1:M); scn.ue = ue(1:M); scn.torig = torig(1:M); scn.M = M;
scn.prio = 3 - scn.type;                       % paging 2, registration 1

% Column-major draws: attempt 1 is the same whatever Amax is.
A = cfg.Amax;
z = randn(rr_stream('fading', base, r), 2*M, A);
scn.X = (z(1:M,:) + 1i*z(M+1:end,:))/sqrt(2);              % M x A, CN(0,1)
scn.u = rand(rr_stream('decoding', base, r), M, cfg.Nrep_cap);   % attempt 1, one per repetition
st = rr_stream('decoding', base + 5e5, r);
scn.uh = [scn.u(:,1), rand(st, M, A-1)];                   % HARQ: one per round
z = randn(rr_stream('fading_reps', base, r), 2*M, cfg.Nrep_cap-1);
scn.Xrep = (z(1:M,:) + 1i*z(M+1:end,:))/sqrt(2);           % extra fades (independent-fade variant)
scn.utrem = rand(rr_stream('trem', base, r), M, 1);        % Trem error, per message
scn.umix  = rand(rr_stream('mix', base, r), M, 1);         % budget-matched FRS assignment
scn.base = base; scn.r = r;
end
