function a = rr_first_step(torig, tgrid)
% Index of the first grid step with tgrid >= torig (numel(tgrid)+1 if none).
T = numel(tgrid);
a = min(max(ceil(torig/(tgrid(2)-tgrid(1))) + 1, 1), T+1);
k = a > 1 & tgrid(max(a-1,1)) >= torig;  a(k) = a(k)-1;
k = a <= T & tgrid(min(a,T)) < torig;    a(k) = a(k)+1;
end
