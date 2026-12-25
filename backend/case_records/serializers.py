from rest_framework import serializers
from .models import CaseExpense, CaseNote


class CaseExpenseSerializer(serializers.ModelSerializer):
    class Meta:
        model = CaseExpense
        fields = [
            'id',
            'case',
            'title',
            'amount',
            'date',
            'category',
            'type',
            'created_at',
            'updated_at',
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class CaseNoteSerializer(serializers.ModelSerializer):
    class Meta:
        model = CaseNote
        fields = [
            'id',
            'case',
            'content',
            'created_at',
            'updated_at',
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']