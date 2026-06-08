function splitC3_old(folder,daxName,varargin)


defaults = cell(0,3);
defaults(end+1,:) = {'zDepth', 'double', 5};
defaults(end+1,:) = {'c3Frequency', 'double', 300};
defaults(end+1,:) = {'overwrite', 'boolean', false};
pars = ParseVariableArguments(varargin, defaults, mfilename);

zDepth = pars.zDepth;
c3Frequency = pars.c3Frequency;
overwrite = pars.overwrite;

testDaxfile = [folder, daxName];
disp("reading "+testDaxfile);
tic;
testDax = ReadDax(testDaxfile,'verbose',false);
toc;

numFrames = size(testDax,3);


c3Frames = c3Frequency:c3Frequency:numFrames;

% Create source and destination index arrays
c1RepIdx = arrayfun(@(f) (f-2*zDepth+1):(f-zDepth), c3Frames, 'UniformOutput', false);
c3Idx = arrayfun(@(f) (f-zDepth+1):f, c3Frames, 'UniformOutput', false);
c1RepIdx = horzcat(c1RepIdx{:});
c3Idx = horzcat(c3Idx{:});

% splits away c3 data and copies preceding c1 data over the c3 data
disp("splitting");
tic;
c3 = testDax(:,:,c3Idx);
testDax(:,:,c3Idx) = testDax(:,:,c1RepIdx);
toc;

c3DaxName = regexprep(daxName,"C1",'C3');
if overwrite
    c1DaxName = daxName;
else
    c1DaxName = regexprep(daxName,"C1",'C1-dup');
end

disp("writing");
tic;
WriteDax(c3,'folder',folder,'daxName',c3DaxName,'verbose',false,'confirmOverwrite',false);
WriteDax(testDax,'folder',folder,'daxName',c1DaxName,'verbose',false,'confirmOverwrite',false);
clear testDax c3;
toc;