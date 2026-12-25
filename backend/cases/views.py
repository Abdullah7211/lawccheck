
from django.db import transaction
from django.utils import timezone
from rest_framework import viewsets, permissions
from rest_framework.exceptions import PermissionDenied

from .models import Case
from .serializers import CaseSerializer
from hearings.models import Hearing
from hearings.views import sync_case_next_hearing


class CaseViewSet(viewsets.ModelViewSet):

    serializer_class = CaseSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Case.objects.filter(lawyer=self.request.user)

    @transaction.atomic
    def perform_create(self, serializer):
        client = serializer.validated_data['client']

        if client.lawyer != self.request.user:
            raise PermissionDenied(
                "You cannot create a case for another lawyer's client."
            )

        case = serializer.save(lawyer=self.request.user)

        if case.next_hearing_date:
            Hearing.objects.create(
                case=case,
                hearing_date=case.next_hearing_date,
                hearing_time=case.next_hearing_time,
                court_name=case.court_name,
                judge_name=case.judge_name,
                status='scheduled',
                is_case_next_hearing=True,
            )

    @transaction.atomic
    def perform_update(self, serializer):
        client = serializer.validated_data.get(
            'client',
            serializer.instance.client
        )

        if client.lawyer != self.request.user:
            raise PermissionDenied(
                "You cannot assign another lawyer's client to your case."
            )

        case = serializer.save()

        next_hearing = Hearing.objects.filter(
            case=case,
            status='scheduled',
            hearing_date__gte=timezone.localdate()
        ).order_by(
            'hearing_date',
            'hearing_time',
            'id'
        ).first()

        if case.next_hearing_date:
            if next_hearing:
                next_hearing.hearing_date = case.next_hearing_date
                next_hearing.hearing_time = case.next_hearing_time
                next_hearing.court_name = case.court_name
                next_hearing.judge_name = case.judge_name
                next_hearing.save()
            else:
                Hearing.objects.create(
                    case=case,
                    hearing_date=case.next_hearing_date,
                    hearing_time=case.next_hearing_time,
                    court_name=case.court_name,
                    judge_name=case.judge_name,
                    status='scheduled',
                    is_case_next_hearing=True,
                )

        else:
            Hearing.objects.filter(
                case=case,
                is_case_next_hearing=True,
                status='scheduled',
            ).delete()

        sync_case_next_hearing(case)
