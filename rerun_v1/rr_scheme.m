function s = rr_scheme(kind, varargin)
% Scheme descriptor. kind: FRS | MIX | THR | ZONE | HARQ | DAARS
s = struct('name',kind,'kind',kind,'N',2,'q',0,'hold_s',0,'hold_sigma',0, ...
    'trem_err',0,'daars',[],'phy',struct(),'bounds_kHz',[], ...
    'pos_sigma',0,'pos_mode','run','precomp',false,'tie','','rtt',false);
for i = 1:2:numel(varargin)
    if ~isfield(s, varargin{i}), error('rr_scheme:field','unknown field %s', varargin{i}); end
    s.(varargin{i}) = varargin{i+1};
end
end
