from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated

from cases.models import Case
from .models import CaseExpense, CaseNote
from .serializers import CaseExpenseSerializer, CaseNoteSerializer


class CaseExpenseViewSet(viewsets.ModelViewSet):
    serializer_class = CaseExpenseSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return CaseExpense.objects.filter(
            lawyer=self.request.user,
            case__lawyer=self.request.user
        )

    def perform_create(self, serializer):
        case_id = self.request.data.get('case')

        if not Case.objects.filter(
            id=case_id,
            lawyer=self.request.user
        ).exists():
            from rest_framework.exceptions import ValidationError
            raise ValidationError({'case': 'Invalid case.'})

        serializer.save(
            lawyer=self.request.user,
            case_id=case_id
        )

    def perform_update(self, serializer):
        case = serializer.validated_data.get(
            'case',
            serializer.instance.case
        )

        if case.lawyer != self.request.user:
            from rest_framework.exceptions import ValidationError
            raise ValidationError({'case': 'Invalid case.'})

        serializer.save(lawyer=self.request.user)


class CaseNoteViewSet(viewsets.ModelViewSet):
    serializer_class = CaseNoteSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return CaseNote.objects.filter(
            lawyer=self.request.user,
            case__lawyer=self.request.user
        )

    def perform_create(self, serializer):
        case_id = self.request.data.get('case')

        if not Case.objects.filter(
            id=case_id,
            lawyer=self.request.user
        ).exists():
            from rest_framework.exceptions import ValidationError
            raise ValidationError({'case': 'Invalid case.'})

        serializer.save(
            lawyer=self.request.user,
            case_id=case_id
        )

    def perform_update(self, serializer):
        case = serializer.validated_data.get(
            'case',
            serializer.instance.case
        )

        if case.lawyer != self.request.user:
            from rest_framework.exceptions import ValidationError
            raise ValidationError({'case': 'Invalid case.'})

        serializer.save(lawyer=self.request.user)