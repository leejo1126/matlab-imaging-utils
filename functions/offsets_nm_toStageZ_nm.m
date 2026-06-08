function stageZ_nm = offsets_nm_toStageZ_nm(offsets,offsets_nm, varargin)
%takes in offsets_nm file from AlignColorsApp as reference and generages the stage Z
%position in nm. 

defaults = cell(0,3);
% data loading
defaults(end+1,:) = {'verbose','boolean',false}; 
defaults(end+1,:) = {'startZ','integer',6}; % 
defaults(end+1,:) = {'endZ','integer',86}; % 
defaults(end+1,:) = {'zDepth','integer',5}; % 
defaults(end+1,:) = {'avgWindow','integer',10}; %window for estimating missing offsets
pars = ParseVariableArguments(varargin,defaults,mfilename);
% matching

%startZ = 6;
%endZ = 86; 
%generate the reference fit
offsetsTransform = polyfit(offsets_nm.offset(pars.startZ:pars.endZ),offsets_nm.z_nm(pars.startZ:pars.endZ),3);

stageZ = offsets.offset;
%Need to fill in bad offsets first
stageZ(stageZ==0) = nan;

if mod(numel(stageZ), pars.zDepth) ~= 0
    error('The total number of offsets (%d) is not a multiple of the zDepth (%d). Check your data.', numel(stageZ), pars.zDepth);
end
stageZ = reshape(stageZ, pars.zDepth, []);
%handle if it is a single timepoint or live imaging:
if size(stageZ,2) ==1
    stageZ = fillmissing(stageZ,'linear',1); % Interpolate first
    stageZ = fillmissing(stageZ,'nearest',1); % Fill any remaining NaNs at the ends
else
    stageZ = fillmissing(stageZ,'movmean', pars.avgWindow, 2); %if live imaging, then interpolate from a window
end

stageZ = reshape(stageZ, numel(stageZ),1); % back to a 1d array

stageZ_nm = polyval(offsetsTransform, stageZ); %convert offset to nm.
end