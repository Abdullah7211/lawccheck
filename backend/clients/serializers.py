
from rest_framework import serializers
from .models import Client


class ClientSerializer(serializers.ModelSerializer):

    class Meta:
        model = Client

        fields = [
            'id',
            'full_name',
            'phone_number',
            'email',
            'client_type',
            'whatsapp_number',
            'address',
            'preferred_contact',
            'notes',
            'created_at',
            'updated_at',
        ]

        read_only_fields = [
            'id',
            'created_at',
            'updated_at',
        ]
