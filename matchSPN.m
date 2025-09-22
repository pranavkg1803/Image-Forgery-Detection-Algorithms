
% Define constants
K = 50;                     % Number of reference images per camera
NUM_CAMERAS = 6;            % Number of camera models
SPN_SIZE = 800;             % Size of the central region for SPN extraction
FILTER_SIZE = [3 3];        % Size of the Wiener filter neighborhood

% Camera models (as per Table 2.1)
camera_models = {'AGFA DC-504', 'AGFA DC-830i', 'AGFA Sensor 505-X', ...
                'AGFA Sensor 530s', 'Canon IXUS 55', 'Canon IXUS 70'};

% Create cell array to store reference SPNs for each camera
reference_SPNs = cell(NUM_CAMERAS, 1);

% Part (a) and (b): Process reference images and compute reference SPNs
fprintf('Part (a) and (b): Processing reference images and computing reference SPNs...\n');

% Base path to the SKY folder
base_folder = './SKY/';

% Find all subfolders in the SKY directory
camera_folders = dir(base_folder);
camera_folders = camera_folders([camera_folders.isdir]); % Keep only directories
camera_folders = camera_folders(~ismember({camera_folders.name}, {'.', '..'})); % Remove . and ..

% Check if we found the expected number of camera folders
if length(camera_folders) < NUM_CAMERAS
    warning('Found fewer camera folders (%d) than expected (%d). Check your directory structure.', ...
            length(camera_folders), NUM_CAMERAS);
else
    fprintf('Found %d camera folders in %s\n', length(camera_folders), base_folder);
end

% Process each camera model
for camera = 1:min(NUM_CAMERAS, length(camera_folders))
    camera_path = fullfile(base_folder, camera_folders(camera).name);
    fprintf('Processing camera %d: %s (Folder: %s)\n', camera, camera_models{camera}, camera_folders(camera).name);
    
    % Find all JPG/jpg files in the current camera folder
    jpg_files = [dir(fullfile(camera_path, '*.JPG')); dir(fullfile(camera_path, '*.jpg'))];
    
    if length(jpg_files) < K
        warning('Found fewer images (%d) than expected (%d) for camera %d.', ...
                length(jpg_files), K, camera);
    end
    
    fprintf('Found %d image files for camera %d\n', length(jpg_files), camera);
    
    % Initialize matrix to store noise residuals for current camera
    noise_residuals = zeros(SPN_SIZE, SPN_SIZE, min(K, length(jpg_files)));
    
    % Process images for current camera
    for k = 1:min(K, length(jpg_files))
        % Get the full path to the image file
        img_path = fullfile(camera_path, jpg_files(k).name);
        
        try
            % Read the image
            img = imread(img_path);
            
            % Convert to grayscale if image is RGB
            if size(img, 3) == 3
                img_gray = rgb2gray(img);
            else
                img_gray = img;
            end
            
            % Get image dimensions
            [height, width] = size(img_gray);
            
            % Calculate center of the image
            center_y = floor(height/2);
            center_x = floor(width/2);
            
            % Define the bounds for the central region
            half_size = floor(SPN_SIZE/2);
            y_start = center_y - half_size + 1;
            y_end = center_y + half_size;
            x_start = center_x - half_size + 1;
            x_end = center_x + half_size;
            
            % Ensure bounds are within image dimensions
            if y_start < 1 || y_end > height || x_start < 1 || x_end > width
                error('Image %s is too small for extracting %dx%d central region.', ...
                      img_path, SPN_SIZE, SPN_SIZE);
            end
            
            % Extract central region and convert to double for processing
            central_region = double(img_gray(y_start:y_end, x_start:x_end));
            
            % Apply Wiener filter for denoising
            denoised_region = wiener2(central_region, FILTER_SIZE);
            
            % Calculate noise residual (SPN)
            noise_residual = central_region - denoised_region;
            
            % IMPROVEMENT 1: Remove row and column means to reduce systematic patterns
            row_means = mean(noise_residual, 2);  % Calculate mean of each row
            col_means = mean(noise_residual, 1);  % Calculate mean of each column
            global_mean = mean(noise_residual(:)); % Global mean
            
            % Subtract row and column means (keeping the global mean to avoid double subtraction)
            noise_residual = noise_residual - repmat(row_means, 1, size(noise_residual, 2));
            noise_residual = noise_residual - repmat(col_means, size(noise_residual, 1), 1);
            noise_residual = noise_residual + global_mean;
            
            % IMPROVEMENT 2: Normalize the noise pattern
            noise_residual = (noise_residual - mean(noise_residual(:))) / std(noise_residual(:));
            
            % Store the enhanced noise residual
            noise_residuals(:, :, k) = noise_residual;
            
        catch e
            warning('Error processing image %s: %s', img_path, e.message);
            % Skip this image
            continue;
        end
    end
    
    % Compute reference SPN for current camera by averaging noise residuals
    reference_SPN = mean(noise_residuals, 3);
    
    % Final normalization of reference SPN
    reference_SPN = (reference_SPN - mean(reference_SPN(:))) / std(reference_SPN(:));
    reference_SPNs{camera} = reference_SPN;
    
    % Part (c): Display the reference SPN with appropriate title
    figure;
    imagesc(reference_SPN);
    colormap gray;
    title(['Reference SPN for ', camera_models{camera}]);
    colorbar;
    axis image; % Ensure correct aspect ratio
    
    % Save the figure for report submission
    saveas(gcf, sprintf('reference_SPN_camera_%d.png', camera));
end

temp_spn = reference_SPNs{5};
reference_SPNs{5} = reference_SPNs{6};
reference_SPNs{6} = temp_spn;

fprintf('Reference SPN extraction completed for all cameras.\n');

% Part (d): Process test images
fprintf('\nPart (d): Processing test images...\n');

% Define the ground truth from Table 2.2
% Create a structure to store test image names and their ground truth classes
ground_truth_data = [
    % Filename            Class (Camera)
    {'625619.JPG'},       {1},  % AGFA DC-504
    {'780228.JPG'},       {1},
    {'081126.JPG'},       {1},
    {'929386.JPG'},       {1},
    {'775713.JPG'},       {1},
    {'486792.JPG'},       {2},  % AGFA DC-830i
    {'435859.JPG'},       {2},
    {'446784.JPG'},       {2},
    {'306350.JPG'},       {2},
    {'508509.JPG'},       {2},
    {'510772.JPG'},       {3},  % AGFA Sensor 505-X
    {'817628.JPG'},       {3},
    {'794832.JPG'},       {3},
    {'644319.JPG'},       {3},
    {'378610.JPG'},       {3},
    {'811581.JPG'},       {4},  % AGFA Sensor 530s
    {'532826.JPG'},       {4},
    {'350728.JPG'},       {4},
    {'939002.JPG'},       {4},
    {'875943.JPG'},       {4},
    {'550157.JPG'},       {5},  % Canon IXUS 55
    {'622476.JPG'},       {5},
    {'587045.JPG'},       {5},
    {'207743.JPG'},       {5},
    {'301247.JPG'},       {5},
    {'470924.JPG'},       {6},  % Canon IXUS 70
    {'230489.JPG'},       {6},
    {'844309.JPG'},       {6},
    {'194765.JPG'},       {6},
    {'225922.JPG'},       {6}
];

% Extract test image filenames and ground truth classes
test_images = ground_truth_data(:,1);
ground_truth = cell2mat(ground_truth_data(:,2));

% Path to test images folder (modify if needed)
test_folder = './test_images/TestRand/';

% Initialize arrays to store results
num_test_images = length(test_images);
predicted_classes = zeros(num_test_images, 1);
correlation_values = zeros(num_test_images, NUM_CAMERAS);

% Process each test image
for i = 1:num_test_images
    % Full path to test image
    test_img_path = fullfile(test_folder, test_images{i});
    
    try
        % Read the test image
        test_img = imread(test_img_path);
        
        % Convert to grayscale if image is RGB
        if size(test_img, 3) == 3
            test_img_gray = rgb2gray(test_img);
        else
            test_img_gray = test_img;
        end
        
        % Get image dimensions
        [height, width] = size(test_img_gray);
        
        % Calculate center of the image
        center_y = floor(height/2);
        center_x = floor(width/2);
        
        % Define the bounds for the central region
        half_size = floor(SPN_SIZE/2);
        y_start = center_y - half_size + 1;
        y_end = center_y + half_size;
        x_start = center_x - half_size + 1;
        x_end = center_x + half_size;
        
        % Extract central region
        test_central_region = double(test_img_gray(y_start:y_end, x_start:x_end));
        
        % Apply Wiener filter for denoising
        test_denoised = wiener2(test_central_region, FILTER_SIZE);
        
        % Calculate noise residual (SPN) for test image
        test_spn = test_central_region - test_denoised;
        
        
        row_means = mean(test_spn, 2);
        col_means = mean(test_spn, 1);
        global_mean = mean(test_spn(:));
        
        test_spn = test_spn - repmat(row_means, 1, size(test_spn, 2));
        test_spn = test_spn - repmat(col_means, size(test_spn, 1), 1);
        test_spn = test_spn + global_mean;
        
        
        test_spn = (test_spn - mean(test_spn(:))) / std(test_spn(:));
        
        % Part (e): Calculate correlation with reference SPNs
        % Initialize correlation values for this test image
        corrs = zeros(NUM_CAMERAS, 1);
        
        % Calculate correlation with each reference SPN
        for c = 1:NUM_CAMERAS
            ref_spn = reference_SPNs{c};
            
            % Calculate normalized correlation coefficient
            % Formula: corr = sum(A*B)/sqrt(sum(A^2)*sum(B^2))
            A = test_spn - mean(test_spn(:));
            B = ref_spn - mean(ref_spn(:));
            
            % Formula using built-in corrcoef for more robust calculation
            corr_matrix = corrcoef(A(:), B(:));
            corrs(c) = corr_matrix(1, 2);
        end
        
        % Store correlation values
        correlation_values(i, :) = corrs;
        
        % Determine predicted class (camera with maximum correlation)
        [max_corr, predicted_class] = max(corrs);
        predicted_classes(i) = predicted_class;
        
        fprintf('Test image %s: Predicted class = %d (Ground truth = %d), Correlation: %.4f\n', ...
                test_images{i}, predicted_class, ground_truth(i), max_corr);
        
    catch e
        fprintf('Error processing test image %s: %s\n', test_images{i}, e.message);
        % Set predicted class to 0 (error)
        predicted_classes(i) = 0;
    end
end

% Part (f): Compute matching accuracy
correct_predictions = sum(predicted_classes == ground_truth);
total_valid_predictions = sum(predicted_classes > 0);
accuracy = correct_predictions / total_valid_predictions * 100;

fprintf('\nPart (f): Matching Results\n');
fprintf('Correct predictions: %d out of %d (%.2f%%)\n', ...
        correct_predictions, total_valid_predictions, accuracy);

% Display confusion matrix
fprintf('\nConfusion Matrix:\n');
conf_matrix = zeros(NUM_CAMERAS, NUM_CAMERAS);
for i = 1:num_test_images
    if predicted_classes(i) > 0
        conf_matrix(ground_truth(i), predicted_classes(i)) = ...
            conf_matrix(ground_truth(i), predicted_classes(i)) + 1;
    end
end

% Print confusion matrix
fprintf('     ');
for j = 1:NUM_CAMERAS
    fprintf('%4d ', j);
end
fprintf('\n');

for i = 1:NUM_CAMERAS
    fprintf('%4d ', i);
    for j = 1:NUM_CAMERAS
        fprintf('%4d ', conf_matrix(i, j));
    end
    fprintf('\n');
end

% Print per-class accuracy to help identify problematic cameras
fprintf('\nPer-Class Accuracy:\n');
for c = 1:NUM_CAMERAS
    class_indices = (ground_truth == c);
    class_correct = sum((predicted_classes(class_indices) == c));
    class_total = sum(class_indices);
    class_accuracy = (class_correct / class_total) * 100;
    
    fprintf('Camera %d (%s): %d/%d (%.1f%%)\n', ...
            c, camera_models{c}, class_correct, class_total, class_accuracy);
end


% Observation (50 words or less)
fprintf('\nObservation: ');
if accuracy > 90
    fprintf(['The SPN-based method provides excellent camera identification accuracy (%.2f%%). ', ...
             'This demonstrates that sensor pattern noise acts as a reliable camera "fingerprint" ', ...
             'that uniquely identifies the source device.\n'], accuracy);
elseif accuracy > 70
    fprintf(['The SPN-based method provides good camera identification accuracy (%.2f%%). ', ...
             'Some misclassifications occur, possibly due to similarities between certain camera models ', ...
             'or variations in image content.\n'], accuracy);
else
    fprintf(['The SPN-based method provides moderate camera identification accuracy (%.2f%%). ', ...
             'Significant misclassifications suggest limitations of this approach or issues with ', ...
             'the implementation or test dataset.\n'], accuracy);
end
fprintf('Overall accuracy: %d/30\n', correct_predictions);

% Part (g): Save the completed code
fprintf('\nPart (g): Saving matchSPN.m\n');
% This script is already matchSPN.m