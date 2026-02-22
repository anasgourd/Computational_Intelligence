% Load your dataset
data = csvread('superconduct.csv', 1, 0);


% Separate features and target variable
X = data(:, 1:end-1);
Y = data(:, end);

% Split the data into training and test sets (e.g., 80% training, 20% test)
[X_train, X_test, Y_train, Y_test] = split(X, Y, 0.20);

% Normalize the training data
xmin_train = min(X_train, [], 1);
xmax_train = max(X_train, [], 1);
X_train = (X_train - repmat(xmin_train, [length(X_train) 1])) ./ (repmat(xmax_train, [length(X_train) 1]) - repmat(xmin_train, [length(X_train) 1]));

% Normalize the test data using training set statistics
X_test = (X_test - repmat(xmin_train, [length(X_test) 1])) ./ (repmat(xmax_train, [length(X_test) 1]) - repmat(xmin_train, [length(X_test) 1]));



%2.select the top features
%numFeaturesToSelect = 10;
numFeaturesToSelect = 4;

% ReliefF feature selection
[ranking, ~] = relieff(X_train, Y_train, 10);  % 10 is the number of nearest neighbors used


% Display feature ranking
disp('Feature Ranking:');
disp(ranking);


% Select the top N features based on ranking
selectedFeatures = ranking(1:numFeaturesToSelect);

% Display the selected features
disp('Selected Features:');
disp(selectedFeatures);
%featureIndices = selectedFeatures;

%X_train_selected = X_train(:, selectedFeatures);
%X_test_selected = X_test(:, selectedFeatures);

feature_Values=1:numFeaturesToSelect; %numFeaturesToSelect
%radius_Values=[0.3, 0.4, 0.5, 0.6, 0.7, 0.8]; 
radius_Values=[0.3 0.5 0.6 0.8 ];
epochs = 100;
errorGoal = 0;
stepSize = 0.01;
decreaseRate = 0.9;
increaseRate = 1.1;

grid_Search_Res=zeros(length(feature_Values)*length(radius_Values), 4);
index=1;
for numOfFeatures = feature_Values

    featureIndices=ranking(1:numOfFeatures);
    X_train_selected=X_train(:, featureIndices);
    trainDataSelectedFeatures=[X_train_selected,Y_train];%because filter by columns for x so i still need all rows for y
     
    for radius=radius_Values
         Folds_ValErrors=[0 0 0 0 0];
         % 5-fold cross-validation loop 
         for i=1:5 
             [X_trnData,X_valData,Y_trnData,Y_valData]=split(X_train_selected,Y_train,0.20);
            
             options = genfisOptions('SubtractiveClustering', 'ClusterInfluenceRange', radius);


             fis = genfis(X_trnData, Y_trnData, options);
            %disp(class(fis));

             
            
            %opt = anfisOptions('InitialFIS', fis, 'EpochNumber', 100,'ValidationData',[X_valData,Y_valData]);
            % Train ANFIS 
            
             
            [trainFis, trainError, ~, valFis, valError] = anfis([X_trnData,Y_trnData], fis, [epochs errorGoal stepSize decreaseRate increaseRate], [],[X_valData,Y_valData] );
            

            Folds_ValErrors(i) = min(valError); %kratame to min tvn erros ,logika apo to teluatio epoch
            
            numOfRules = max(size(fis.rule));
            
         
         end
        meanValError = mean(Folds_ValErrors);
        grid_Search_Res(index, 1) = numOfFeatures;  % Number of selected features
        grid_Search_Res(index, 2) = radius;         % Radius value
        grid_Search_Res(index, 3) = meanValError;    % Minimum validation error
        grid_Search_Res(index, 4)=numOfRules;
        %kratvn ton arithmo rules tou teleutaiou fold.
        %isvs kltera ton pio syxno,alla epeidi gia standard iteration gnka
        %idioi oi arithmoi tvn rules arkei auto mallon.den exei poly
        %simasia
        
        index = index + 1;

    end
end


save('gridSearchData.mat', 'grid_Search_Res');


%find best params
minErrorTriplet = grid_Search_Res(:, 3);
min_of_minErrors=min(minErrorTriplet);
idx = find(minErrorTriplet==min_of_minErrors);
minError_row = grid_Search_Res(idx, :);

bestNumOfFeatures= minError_row(1);
bestRadius = minError_row(2);
save('min_params.mat', 'minError_row');

%final model training

%split the 80% we used for hyperparameter tuning to 60% training 20%
%validation
best_features=ranking(1:bestNumOfFeatures);

X_train_bestfeatures=X_train(:,best_features); %pairnv apo 80% arxiko train ta features pou thelv

X_test_bestfeatures=X_test(:,best_features); %pairnv apo 20% arxiko test ta features pou thelv


[X_train_final_data, X_val_final_data, Y_train_final_data, Y_val_final_data] = split(X_train_bestfeatures, Y_train, 0.20);



%generate inital fis 
options = genfisOptions('SubtractiveClustering', 'ClusterInfluenceRange', bestRadius);
finalFis = genfis(X_train_final_data, Y_train_final_data, options);






writeFIS(finalFis, 'finalFis.fis');%gia na deis to fis prin ti veltistopoiisi apo to validation set,arxiko meta apo grid search

%apo matlab doc

opt = anfisOptions('InitialFIS', finalFis, 'EpochNumber', 100);
opt.ValidationData =[X_val_final_data,Y_val_final_data];

[trainFis, trainError, ~, valFis, valError] = anfis([X_train_final_data, Y_train_final_data],opt);


writeFIS(valFis, 'valFis.fis'); 





% plot learning curves
figure(3);
plot([trainError valError], 'LineWidth',2); grid on;
xlabel('# of Iterations'); ylabel('Error');
legend('Training Error', 'Validation Error' );
title('Learning Curves');


%Evaluation
model=valFis;
Y_test_pred = evalfis(X_test_bestfeatures, model);

%plot predicted and y values
figure(4);
plot(Y_test_pred, 'o');
hold on;
plot(Y_test);
legend('predicted', 'actual');
xlabel('# of sample'); 
ylabel('output value');
title('True-Predicted Values for test set');
xlim([0, size(Y_test, 1)]);
%Sets the x-axis limits to range from 0 to the number of samples in the test set (size(Y_testData, 1)), ensuring the plot covers all the test data.

%plot error
% Calculate the error between predicted and actual values
testError = Y_test - Y_test_pred;

% Plot the error in figure 5
figure(5);
plot(testError, '-o');
xlabel('# of sample');
ylabel('Error (Y_{test} - Y_{test\_pred})');
title('Prediction Error for Test Set');
xlim([0, size(Y_test, 1)]);
grid on;

%
figure(6);
plot3(grid_Search_Res(:, 1), grid_Search_Res(:, 2), grid_Search_Res(:, 3), 'x');
grid on;
xlabel('# of features');
ylabel('Radius');
zlabel('Error')
title('Error as a result of the number of features & radius');




%compute metrics

% Υπολογισμός RMSE για το σύνολο ελέγχου
rmse_chk = sqrt(mean(testError.^2));


% Υπολογισμός NMSE για το σύνολο ελέγχου
nmse_chk = mean(testError.^2) / var(Y_test);


% Υπολογισμός NDEI για το σύνολο ελέγχου
ndei_chk = sqrt(nmse_chk);


% Υπολογισμός R^2 για το σύνολο ελέγχου
sst_chk = sum((Y_test - mean(Y_test)).^2);
ssr_chk = sum(testError.^2);
r2_chk = 1 - (ssr_chk / sst_chk);

% Create a table with the metrics
MetricNames = {'RMSE'; 'NMSE'; 'NDEI'; 'R^2'};
MetricValues = [rmse_chk; nmse_chk; ndei_chk; r2_chk];

% Create the table
ResultsTable = table(MetricNames, MetricValues);

% Display the table
disp(ResultsTable);

% Save the table to a CSV file
writetable(ResultsTable, 'ResultsTable.csv');



function [X_train, X_test, Y_train, Y_test] = split(X, Y, test_ratio)
    % Step 1: Get the number of samples
    num_samples = size(X, 1);

    % Step 2: Determine the number of test samples
    num_test_samples = round(num_samples * test_ratio);

    % Step 3: Generate a random permutation of the indices
    rand_indices = randperm(num_samples);

    % Step 4: Split the data into training and test sets
    test_indices = rand_indices(1:num_test_samples);
    train_indices = rand_indices(num_test_samples+1:end);

    % Step 5: Create the training and test sets
    X_train = X(train_indices, :);
    X_test = X(test_indices, :);
    Y_train = Y(train_indices, :);
    Y_test = Y(test_indices, :);
end


