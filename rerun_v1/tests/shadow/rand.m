function u = rand(varargin) %#ok<STOUT>
% TEST ONLY: deterministic replacement so originals can be compared exactly.
global SH_U
if nargin == 0, u = SH_U; else, u = builtin('rand', varargin{:}); end
end
