function regions = findDensities(image3D, mask2D, varargin)
% findDensities - Find connected regions in 3D image based on threshold and size criteria
%
% Inputs:
%   image3D   - 3D image array (y, x, z)
%   mask2D    - 2D binary mask (y, x) to apply to each z-slice
%   ... (varargin for threshold, minSize, maxSize, etc.)
%
% Output:
%   regions   - cell array of region structures, each containing:
%               .PixelIdxList    - linear indices of pixels in the region
%               .CenterOfMass    - [y, x, z] intensity-weighted centroid
%               .Volume          - number of voxels in the region
%               .Area            - number of pixels in the widest z-slice
%               .TotalIntensity  - sum of pixel intensities in the region

defaults = cell(0,3);

defaults(end+1,:) = {'threshold','float',2};
defaults(end+1,:) = {'minSize','integer',10};
defaults(end+1,:) = {'maxSize','integer',100};
defaults(end+1,:) = {'watershed','boolean',false};
defaults(end+1,:) = {'watershed_method', 'string', 'distance'};
defaults(end+1,:) = {'marker_h',  'float',   2}; % I think this should be a fraction of median pixel intensity
pars = ParseVariableArguments(varargin,defaults,mfilename);

% Convert image to double for calculations
image3D = double(image3D);
mask2D = logical(mask2D);

% Find bounding box of the mask to reduce computation
[maskRows, maskCols] = find(mask2D);
if isempty(maskRows)
    warning('Input mask is empty. No regions can be found.');
    regions = {};
    return;
end
minRow = min(maskRows);
maxRow = max(maskRows);
minCol = min(maskCols);
maxCol = max(maskCols);

% Store offset for coordinate conversion back to original image
rowOffset = minRow - 1;
colOffset = minCol - 1;

% Crop the image and mask to bounding box
croppedImage = image3D(minRow:maxRow, minCol:maxCol, :);
croppedMask = mask2D(minRow:maxRow, minCol:maxCol);

% Apply mask to cropped image
maskedImage = zeros(size(croppedImage));
for z = 1:size(croppedImage, 3)
    maskedImage(:, :, z) = croppedImage(:, :, z) .* croppedMask;
end

%{
 Calculate mean value across all masked pixels (excluding zeros)
maskedPixels = maskedImage(maskedImage > 0);
if isempty(maskedPixels)
   warning('No pixels found in masked region after applying mask to image.');
   regions = {};
   return;
end
%}
%it might be better to assess mean from mip
% ignore 0 valued pixels (most likely the masked backround)
mip = max(maskedImage, [], 3);
meanValue = mean(mip(mip>0));
%medianValue = median(mip(mip>0));

% Create binary image based on threshold
thresholdValue = pars.threshold * meanValue;
binaryImage = and(maskedImage > thresholdValue, ...
    maskedImage > 30); % some small intensity gating to rule out noise

if pars.watershed
    switch lower(pars.watershed_method)
        case 'distance'
            topography = -bwdist(~binaryImage);
            markers = imextendedmax(topography, pars.marker_h);
            topography_modified = imimposemin(topography, markers);

        case 'intensity'
            topography = -maskedImage;
            topography(maskedImage == 0) = Inf;
            markers = imextendedmin(topography, pars.marker_h);
            topography_modified = imimposemin(topography, markers);

        otherwise
            error('Invalid ''watershed_method''. Choose ''distance'' or ''intensity''.');
    end
    L = watershed(topography_modified);
    binaryImage(L == 0) = 0;
    cc = bwconncomp(binaryImage, 6);
else
    cc = bwconncomp(binaryImage, 6);
end

% Filter regions by size
validRegions = [];
for i = 1:cc.NumObjects
    regionSize = length(cc.PixelIdxList{i});
    if regionSize >= pars.minSize && regionSize <= pars.maxSize
        validRegions = [validRegions, i];
    end
end

% Create output structure with coordinates converted back to original image
regions = cell(length(validRegions), 1);
originalSize = size(image3D);

for i = 1:length(validRegions)
    regionIdx = validRegions(i);
    croppedPixelList = cc.PixelIdxList{regionIdx};

    % Convert linear indices to subscripts in cropped image
    [crop_y, crop_x, crop_z] = ind2sub(size(binaryImage), croppedPixelList);

    % Convert coordinates back to original image space
    orig_y = crop_y + rowOffset;
    orig_x = crop_x + colOffset;
    orig_z = crop_z; % z coordinates don't change

    % --- GET WIDEST 2D AREA ---
    % Count the number of pixels in each z-slice for this region.
    slice_counts = groupcounts(orig_z(:)); 
    
    % The 'Area' is the maximum count from any single slice.
    max_area = max(slice_counts);
    % ---

    % Convert back to linear indices in original image
    originalPixelList = sub2ind(originalSize, orig_y, orig_x, orig_z);

    % Calculate the Center of Mass
    regionIntensities = maskedImage(croppedPixelList);
    totalIntensity = sum(regionIntensities);
    
    com_y = sum(orig_y(:) .* regionIntensities(:)) / totalIntensity;
    com_x = sum(orig_x(:) .* regionIntensities(:)) / totalIntensity;
    com_z = sum(orig_z(:) .* regionIntensities(:)) / totalIntensity;

    centerOfMass = [com_y, com_x, com_z];

    % Store region information
    regions{i} = struct(...
        'CenterOfMass', centerOfMass, ...
        'Volume', length(originalPixelList), ... % Total number of voxels
        'Area', max_area, ...                   % Max pixels in any z-slice
        'TotalIntensity', totalIntensity,...
        'PixelIdxList', originalPixelList);
end
end