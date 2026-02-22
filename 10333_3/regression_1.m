data = readmatrix('airfoil_self_noise.dat');
%disp(size(data));  % Should display [1503, 6]
%disp(head(data));  % Display the first few rows of the data
numSamples = size(data, 1);
idx = randperm(numSamples);
%disp(numSamples);
%disp(idx);
trainSize = round(0.6 * numSamples);
valSize = round(0.2 * numSamples);

Dtrn = data(idx(1:trainSize), :);
Dval = data(idx(trainSize+1:trainSize+valSize), :);
Dchk = data(idx(trainSize+valSize+1:end), :);

X_train = Dtrn(:, 1:end-1);
Y_train = Dtrn(:, end);
X_val = Dval(:, 1:end-1);
Y_val = Dval(:, end);
X_chk = Dchk(:, 1:end-1);
Y_chk = Dchk(:, end);
%disp(Y_train);
targetValues = data(:, end);


% Calculate range and basic statistics
minTarget = min(targetValues);
maxTarget = max(targetValues);
meanTarget = mean(targetValues);
medianTarget = median(targetValues);

fprintf('Min target value: %.2f\n', minTarget);
fprintf('Max target value: %.2f\n', maxTarget);
fprintf('Mean target value: %.2f\n', meanTarget);
fprintf('Median target value: %.2f\n', medianTarget);

% Define a function to normalize data
normalize = @(x) (x - min(x)) ./ (max(x) - min(x));
inputs=normalize(X_train);

output=Y_train;

data_for_train = [normalize(X_train), Y_train];
data_for_val = [normalize(X_val), Y_val];

% Concatenate both datasets
data_combined = [data_for_train; data_for_val];
% Load the FIS model from the file
fis = readfis('TSK_Model1.fis');

options = anfisOptions('InitialFis', fis, 'EpochNumber', 500, 'ErrorGoal', 0.01, 'ValidationData',data_for_val);
%auto allagi me basi gkomena meta
% Train the model
%[trainedFIS, trainError, ~, checkFis, checkError] = anfis(data_for_train, fis, options);
%trained_fis=anfis(data_for_train,options);
[trained_fis, trainError, ~, checkFis, checkError] = anfis(data_for_train, options);
%ok

% Αριθμός εισόδων
numInputs = 5;

% Δημιουργία νέου παραθύρου για το plot
figure;

%ZITOUMENO 1
% Βρόχος για κάθε είσοδο
for i = 1:numInputs
    % Δημιουργία subplot για κάθε είσοδο
    subplot(numInputs, 1, i);
    
    % Απεικόνιση των συναρτήσεων συμμετοχής για την τρέχουσα είσοδο
    plotmf(trained_fis, 'input', i);
    
    
    title(['Membership Functions for Input ', num2str(i)]);
end

%ZITOUMENO 2
% Δημιουργία νέου παραθύρου για τα διαγράμματα μάθησης
figure;

% Απεικόνιση του σφάλματος εκπαίδευσης (training error)
plot(1:length(trainError), trainError, 'b', 'LineWidth', 2);
hold on;

% Απεικόνιση του σφάλματος επικύρωσης (checking error)
plot(1:length(checkError), checkError, 'r', 'LineWidth', 2);

% Προσθήκη τίτλου και ετικετών στα άξονες
title('Learning Curves: Training and Validation Errors');
xlabel('Iterations');
ylabel('RMSE');

% Προσθήκη υπομνήματος
legend('Training Error', 'Validation Error');

% Προσαρμογή της διάταξης
grid on;
hold off;


%ZITOUMENO 3
% Υπολογισμός προβλέψεων για το σύνολο εκπαίδευσης
pred_train = evalfis(trained_fis,normalize(X_train));

%ISVS EDV ALLAGI NA KAN STOVAL_FIS APOTELESMATA?
% Υπολογισμός σφαλμάτων για το σύνολο εκπαίδευσης
error_train = Y_train - pred_train;

% Υπολογισμός προβλέψεων για το σύνολο ελέγχου
pred_chk = evalfis(trained_fis,normalize(X_chk));

% Υπολογισμός σφαλμάτων για το σύνολο ελέγχου
error_chk = Y_chk - pred_chk;

pred_val = evalfis(trained_fis, normalize(X_val));

error_val = Y_val - pred_val;

% Δημιουργία νέου παραθύρου για τα διαγράμματα σφαλμάτων πρόβλεψης
figure;

% Plot prediction errors for the training set
subplot(3, 1, 1);  % Use 3 rows now for training, validation, and testing
plot(1:length(error_train), error_train, 'b', 'LineWidth', 2);
title('Prediction Errors - Training Set');
xlabel('Sample Index');
ylabel('Error');
grid on;

% Plot prediction errors for the validation set
subplot(3, 1, 2);
plot(1:length(error_val), error_val, 'g', 'LineWidth', 2);
title('Prediction Errors - Validation Set');
xlabel('Sample Index');
ylabel('Error');
grid on;

% Plot prediction errors for the testing set
subplot(3, 1, 3);
plot(1:length(error_chk), error_chk, 'r', 'LineWidth', 2);
title('Prediction Errors - Testing Set');
xlabel('Sample Index');
ylabel('Error');
grid on;




% Υπολογισμός RMSE για το σύνολο εκπαίδευσης
rmse_train = sqrt(mean(error_train.^2));

% Υπολογισμός RMSE για το σύνολο ελέγχου
rmse_chk = sqrt(mean(error_chk.^2));

% Υπολογισμός RMSE για το σύνολο επικύρωσης
rmse_val = sqrt(mean(error_val.^2));

% Υπολογισμός NMSE για το σύνολο εκπαίδευσης
nmse_train = mean(error_train.^2) / var(Y_train);

% Υπολογισμός NMSE για το σύνολο ελέγχου
nmse_chk = mean(error_chk.^2) / var(Y_chk);

% Υπολογισμός NMSE για το σύνολο επικύρωσης
nmse_val = mean(error_val.^2) / var(Y_val);

% Υπολογισμός NDEI για το σύνολο εκπαίδευσης
ndei_train = sqrt(nmse_train);

% Υπολογισμός NDEI για το σύνολο ελέγχου
ndei_chk = sqrt(nmse_chk);

% Υπολογισμός NDEI για το σύνολο επικύρωσης
ndei_val = sqrt(nmse_val);

% Υπολογισμός R^2 για το σύνολο εκπαίδευσης
sst_train = sum((Y_train - mean(Y_train)).^2);
ssr_train = sum(error_train.^2);
r2_train = 1 - (ssr_train / sst_train);

% Υπολογισμός R^2 για το σύνολο ελέγχου
sst_chk = sum((Y_chk - mean(Y_chk)).^2);
ssr_chk = sum(error_chk.^2);
r2_chk = 1 - (ssr_chk / sst_chk);

% Υπολογισμός R^2 για το σύνολο επικύρωσης
sst_val = sum((Y_val - mean(Y_val)).^2);
ssr_val = sum(error_val.^2);
r2_val = 1 - (ssr_val / sst_val);

% Παρουσίαση αποτελεσμάτων σε πίνακα για training, testing, validation
results_table = table([rmse_train; rmse_chk; rmse_val], [nmse_train; nmse_chk; nmse_val], ...
                      [ndei_train; ndei_chk; ndei_val], [r2_train; r2_chk; r2_val], ...
                      'VariableNames', {'RMSE', 'NMSE', 'NDEI', 'R2'}, ...
                      'RowNames', {'Training', 'Testing', 'Validation'});

disp('Performance Metrics:');
disp(results_table);
