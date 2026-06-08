function croppedImg = cropAroundLocus(point_nm, img, stageZ_nm, varargin)
% Creates a 2D interpolated crop from a 3D image stack around a 3D nanometer coordinate.
% This version uses an array of actual stage Z-positions for accurate Z-interpolation.
%
% Inputs:
%   point_nm    - [x, y, z] coordinates of the locus center in nanometers.
%   img         - The 3D image stack (y, x, z) for the current frame.
%   stageZ_nm   - A vector containing the actual Z-position (in nm) for each Z-slice of 'img'.
%                 Its length must equal size(img, 3).
%   varargin:
%     'pixel_size_xy_nm' - Pixel size in x,y dimensions (nm). Default: 108.
%     'cropSize'         - The half-width of the crop box in pixels. Default: 10 (for an 21x21 crop).
%
% Output:
%   croppedImg  - A 2D (2*cropSize+1) x (2*cropSize+1) image.
%                 Regions outside the original image are filled with NaN.

% --- Define and Parse Input Arguments ---
defaults = cell(0,3);
defaults(end+1,:) = {'pixel_size_xy_nm', 'integer', 108};
defaults(end+1,:) = {'cropSize', 'integer', 10};
pars = ParseVariableArguments(varargin, defaults, mfilename);

% --- Input Validation ---
if isempty(stageZ_nm)
    error('The "stageZ_nm" vector, containing Z-positions for each slice, must be provided.');
end
if length(stageZ_nm) ~= size(img,3)
    error('The length of "stageZ_nm" (%d) must match the Z-dimension of the image "img" (%d).', ...
          length(stageZ_nm), size(img,3));
end
% Ensure stageZ_nm is a column vector for consistency
stageZ_nm = stageZ_nm(:);

% --- XY Coordinate and Crop Box Calculation (No changes here) ---
% Convert XY from nm to pixel coordinates
point_pixels_y = point_nm(2) / pars.pixel_size_xy_nm;
point_pixels_x = point_nm(1) / pars.pixel_size_xy_nm;

% Round to nearest integer pixel to define the center of the crop
center_y = round(point_pixels_y);
center_x = round(point_pixels_x);

% Define desired crop boundaries
y_min = center_y - pars.cropSize;
y_max = center_y + pars.cropSize;
x_min = center_x - pars.cropSize;
x_max = center_x + pars.cropSize;

% Initialize output with zeros (for regions outside the original image)
croppedImg = zeros(2*pars.cropSize+1, 2*pars.cropSize+1);


% Check for any overlap with the image in XY
if y_max < 1 || y_min > size(img,1) || x_max < 1 || x_min > size(img,2)
    return;
end

% Calculate actual boundaries clamped to image limits
img_y_min = max(1, y_min);
img_y_max = min(size(img,1), y_max);
img_x_min = max(1, x_min);
img_x_max = min(size(img,2), x_max);

% Calculate corresponding indices in the output crop array
crop_y_start = img_y_min - y_min + 1;
crop_y_end = img_y_max - y_min + 1;
crop_x_start = img_x_min - x_min + 1;
crop_x_end = img_x_max - x_min + 1;


% --- Z-Coordinate Interpolation using stageZ_nm ---
%% MODIFIED: This entire section replaces the old z-coordinate logic.

target_z_nm = point_nm(3);

% Find the index of the slice immediately below or at the target z
z_idx_bottom = find(stageZ_nm <= target_z_nm, 1, 'last');

% Case 1: Target Z is below the entire stack. Use the first slice.
if isempty(z_idx_bottom)
    z_slice = 1;
    img_slice = img(img_y_min:img_y_max, img_x_min:img_x_max, z_slice);
    
% Case 2: Target Z is at or above the last slice. Use the last slice.
elseif z_idx_bottom == length(stageZ_nm)
    z_slice = length(stageZ_nm);
    img_slice = img(img_y_min:img_y_max, img_x_min:img_x_max, z_slice);

% Case 3: Target Z is exactly on a slice. Use that slice.
% (Using a small tolerance for floating point comparison)
elseif abs(stageZ_nm(z_idx_bottom) - target_z_nm) < 1e-9 
    z_slice = z_idx_bottom;
    img_slice = img(img_y_min:img_y_max, img_x_min:img_x_max, z_slice);

% Case 4: Target Z is between two slices. Perform linear interpolation.
else
    z_idx_top = z_idx_bottom + 1;
    
    % Get the actual Z positions of the bounding slices
    z_pos_bottom = stageZ_nm(z_idx_bottom);
    z_pos_top = stageZ_nm(z_idx_top);
    
    % Calculate the interpolation weights based on actual distance
    total_z_dist = z_pos_top - z_pos_bottom;
    weight_top = (target_z_nm - z_pos_bottom) / total_z_dist;
    weight_bottom = 1 - weight_top; % Or (z_pos_top - target_z_nm) / total_z_dist
    
    % Extract the XY crop from the two bounding Z-slices
    bottomSlice = img(img_y_min:img_y_max, img_x_min:img_x_max, z_idx_bottom);
    topSlice = img(img_y_min:img_y_max, img_x_min:img_x_max, z_idx_top);
    
    % Perform the weighted average
    img_slice = topSlice * weight_top + bottomSlice * weight_bottom;
end

% --- Final Assembly ---

% Place the extracted (and possibly interpolated) image data into the crop
croppedImg(crop_y_start:crop_y_end, crop_x_start:crop_x_end) = img_slice;

end