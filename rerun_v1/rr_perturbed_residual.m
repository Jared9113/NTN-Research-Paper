function f = rr_perturbed_residual(cfg, scn, geo, sigma_m, mode)
% Residual Doppler at the estimated UE position: true position plus N(0,sigma)
% on x and on y, put back on the sphere. mode 'run': one draw per UE per run;
% 'step': a new draw every 0.1 s step. The same normals are used for all sigma.
st = rr_stream('poserr', scn.base, scn.r);
if strcmp(mode,'run')
    P = scn.UE_pos(:,1:2) + sigma_m*randn(st, cfg.N_UE, 2);
    P = [P, sqrt(cfg.Re^2 - sum(P.^2,2))];
else
    z = randn(st, geo.T, cfg.N_UE, 2);
    P = zeros(geo.T, cfg.N_UE, 3);
    P(:,:,1) = scn.UE_pos(:,1)' + sigma_m*z(:,:,1);
    P(:,:,2) = scn.UE_pos(:,2)' + sigma_m*z(:,:,2);
    P(:,:,3) = sqrt(cfg.Re^2 - P(:,:,1).^2 - P(:,:,2).^2);
end
f = rr_doppler(cfg, geo.sat, geo.vel, P) - geo.fref;
end
