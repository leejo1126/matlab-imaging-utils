%function to split "channel 3" (usually protein like mcp or 53bp1) images
%which was taken on scope 2. Every 30 s, 0.5s (5 z slices) laser was
%switched from ch1 (547nm) to "ch3" (646nm), resulting in mostly 2 color
%movie with occational channel 3. This will split away the channel 3 into
%a separate dax file, and also replace the corresponding slices with blank
%images so the spot fitter doesn't get confused.
function splitC3(folder,daxName,varargin)

defaults = cell(0,3);
defaults(end+1,:) = {'zDepth', 'double', 5};
defaults(end+1,:) = {'c3Frequency', 'double', 300};
defaults(end+1,:) = {'confirmOverwrite', 'boolean', false};
defaults(end+1,:) = {'replaceC1', 'boolean', false};
pars = ParseVariableArguments(varargin, defaults, mfilename);

zDepth = pars.zDepth;
c3Frequency = pars.c3Frequency;
confirmOverwrite = pars.confirmOverwrite;
replaceC1 = pars.replaceC1;

%folder = 'D:\2025-06-24_3_color_split_test\test - Copy\';
%daxName = 'test_0001_C1.dax';

c1Daxfile = [folder, daxName];
c3DaxName = regexprep(daxName,'C1', 'C3');

%this is to read the info of the movie
[movie, infoFile, infoFileRoi,memoryMap,memMapToFrame] = ...
    ReadDax(c1Daxfile,'startFrame',1,'endFrame',1,'verbose',false);

%where c3 frames would be found
c3Frames = c3Frequency:c3Frequency:infoFile.number_of_frames;

%reads c3 frames and appends it for every c3 frames
c3 = [];
disp('reading c3');
tic;
for i = c3Frames
    c3f = ReadDax(c1Daxfile,'startFrame',i-zDepth+1,'endFrame',i,'verbose',false);
    c3 = cat(3, c3, c3f);
end
toc;

%write c3 dax
disp('writing c3');
tic;
WriteDax(c3,'folder',folder,'daxName',c3DaxName,'verbose',false,'confirmOverwrite',confirmOverwrite);
toc;

%replace C1 frames with empty frames if specified
if replaceC1
    disp('replacing C1 with empty frames')
    tic;
    fid = fopen(c1Daxfile,'r+');
    [x,y,z] = size(c3);
    frameSize = x*y;
    emptyFrames = zeros(frameSize*zDepth,1,'uint16');
    for j = c3Frames
        %likely should provide byte ordering but if it's just zeros maybe its
        %alright?
        fseek(fid,(frameSize*(j - zDepth))*16/8,'bof'); %points to the c3 frames
        %numbers = fread(fid,5,'uint16','l');
        %disp(numbers);
        fwrite(fid,emptyFrames,'uint16');
    end
    toc;
end

