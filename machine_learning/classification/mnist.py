from sklearn.datasets import fetch_openml
import pandas as pd
import numpy as np
mnist = fetch_openml('mnist_784', version=1)

x  = mnist['data'].to_numpy()
y = mnist['target'].to_numpy()


some_digit = x[0]
some_digit_label = y[0]
some_digit_image = some_digit.reshape(28,28)


y = y.astype(np.uint8)
X_train, X_test, y_train, y_test = x[:60000], y[60000:], y[:60000], y[60000:]

y_train_5 = (y_train == 5)
y_test_5 = (y_test == 5)

from sklearn.linear_model import SGDClassifier
sgd_clf = SGDClassifier(random_state=42)
sgd_clf.fit(X_train, y_train_5)

print(sgd_clf.predict([some_digit]))
