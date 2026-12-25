from rest_framework import serializers

from .models import Document
from cases.models import Case


class DocumentSerializer(serializers.ModelSerializer):
    cases = serializers.PrimaryKeyRelatedField(
        many=True,
        queryset=Case.objects.all(),
        required=False
    )

    class Meta:
        model = Document
        fields = [
            'id',
            'cases',
            'title',
            'document_type',
            'file',
            'description',
            'uploaded_at',
        ]
        read_only_fields = ['id', 'uploaded_at']

    def to_internal_value(self, data):
        if hasattr(data, 'getlist'):
            data = data.copy()
            case_ids = data.getlist('cases')

            if case_ids:
                data.setlist('cases', case_ids)

        return super().to_internal_value(data)

    def validate_cases(self, value):
        request = self.context.get('request')

        if request:
            for case in value:
                if case.lawyer_id != request.user.id:
                    raise serializers.ValidationError(
                        "You cannot link documents to another lawyer's case."
                    )

        return value

    def validate_file(self, value):
        max_size = 25 * 1024 * 1024

        if value.size > max_size:
            raise serializers.ValidationError(
                "File size cannot exceed 25 MB."
            )

        if not value.name.lower().endswith('.pdf'):
            raise serializers.ValidationError(
                "Only PDF files are allowed."
            )

        return value