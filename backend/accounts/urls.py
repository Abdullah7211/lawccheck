
from django.urls import path

from .views import (
    RegisterView,
    ProfileView,
    LogoutView,
    PhoneChangeRequestView,
    PhoneChangeVerifyView,
    PasswordChangeView,
)

from .authentication import (
    ApprovedTokenObtainPairView,
    ApprovedTokenRefreshView,
)


urlpatterns = [
    path('register/', RegisterView.as_view(), name='register'),

    path('login/', ApprovedTokenObtainPairView.as_view(), name='login'),

    path(
        'token/refresh/',
        ApprovedTokenRefreshView.as_view(),
        name='token_refresh'
    ),

    path('profile/', ProfileView.as_view(), name='profile'),

    path('logout/', LogoutView.as_view(), name='logout'),

    path(
        'phone/change/request/',
        PhoneChangeRequestView.as_view(),
        name='phone_change_request'
    ),

    path(
        'phone/change/verify/',
        PhoneChangeVerifyView.as_view(),
        name='phone_change_verify'
    ),

    path(
        'password/change/',
        PasswordChangeView.as_view(),
        name='password_change'
    ),
]
