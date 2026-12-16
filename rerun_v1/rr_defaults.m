function cfg = rr_defaults()
% Paper parameters (Table IV), copied from comprehensive_baseline_comparison.m
% and the defaults inside simulate_*_run.m. No result numbers in this file.
cfg.N_UE = 50;            cfg.area = 100e3;        cfg.dur = 600;
cfg.dt = 0.1;             cfg.Tslot = 1e-3;        cfg.nslots = 8;
cfg.lam_p = 1/20;         cfg.lam_r = 1/450;
cfg.fc = 2e9;             cfg.c = 3e8;             cfg.alt = 1200e3;
cfg.incl = 87.9;          cfg.period = 108*60;     cfg.elmin = 10;
cfg.PLth = 195;           cfg.Re = 6371e3;
% physical layer (a scheme may override any of these through s.phy)
cfg.phy = struct('EbN0_dB',8,'df',15e3,'L_bits',100,'K_dB',7,'PER_scale',1, ...
    'doppler_on',true,'fading_on',true,'indep_fade',false);
cfg.bounds_kHz = [0.95 2.10 3.76];
% DAARS parameters
cfg.daars = struct('d1',1,'d2',2,'d3',3,'prio',1,'Twin',30,'win',1,'Nmax',5);
cfg.zone_elev = [20 40];  cfg.zone_N = [3 2 1];    % low -> high elevation
cfg.tie = 'fifo';          % 'fifo' (paper) or 'original' (see rr_order.m)
cfg.grid = '100ms';        % '100ms' (original scheduler) or '1ms' (item R3)
cfg.slot_pos = 0:99;       % usable control slots in a 0.1 s frame ('1ms' only)
% random-draw dimensions
cfg.Nrep_cap = 5;         cfg.Amax = 64;           % max reps, max HARQ rounds
end
