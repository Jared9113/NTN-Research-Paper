function [fD, d, el] = rr_doppler(cfg, sat, vel, P)
% Doppler (Hz), slant range (m), elevation (deg) for UE positions P. P is
% N x 3 (fixed positions) or T x N x 3 (positions resampled every step).
if ndims(P) == 3, px = P(:,:,1); py = P(:,:,2); pz = P(:,:,3);
else, px = P(:,1)'; py = P(:,2)'; pz = P(:,3)'; end
rx = sat(:,1)-px; ry = sat(:,2)-py; rz = sat(:,3)-pz;
d = sqrt(rx.^2 + ry.^2 + rz.^2);
fD = cfg.fc/cfg.c * (vel(:,1).*rx + vel(:,2).*ry + vel(:,3).*rz)./d;
if nargout > 2
    pn = sqrt(px.^2+py.^2+pz.^2);
    vert = (rx.*px + ry.*py + rz.*pz)./pn;
    el = atan2d(vert, sqrt(max(d.^2 - vert.^2, 0)));
end
end
