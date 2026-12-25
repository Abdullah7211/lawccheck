
from django.contrib import admin
from django.contrib.auth.admin import UserAdmin

from .models import User


@admin.register(User)
class CustomUserAdmin(UserAdmin):

    list_display = (
        'phone_number',
        'first_name',
        'last_name',
        'is_approved',
        'is_active',
        'is_staff',
    )

    list_filter = (
        'is_approved',
        'is_active',
        'is_staff',
    )

    search_fields = (
        'phone_number',
        'first_name',
        'last_name',
        'email',
    )

    ordering = ('phone_number',)

    fieldsets = (
        (None, {'fields': ('phone_number', 'password')}),
        ('Personal information', {
            'fields': ('first_name', 'last_name', 'email')
        }),
        ('Approval and permissions', {
            'fields': (
                'is_approved',
                'is_active',
                'is_staff',
                'is_superuser',
                'groups',
                'user_permissions',
            )
        }),
        ('Important dates', {
            'fields': ('last_login', 'date_joined')
        }),
    )

    add_fieldsets = (
        (None, {
            'classes': ('wide',),
            'fields': (
                'phone_number',
                'password1',
                'password2',
                'is_approved',
                'is_staff',
                'is_superuser',
            ),
        }),
    )
