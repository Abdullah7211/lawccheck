from django.db import models
from django.conf import settings


class CaseExpense(models.Model):
    EXPENSE_CATEGORIES = [
        ('Travel', 'Travel'),
        ('Court fees', 'Court fees'),
        ('Printing', 'Printing'),
        ('Stationery', 'Stationery'),
        ('Other', 'Other'),
    ]

    EXPENSE_TYPES = [
        ('Personal', 'Personal'),
        ('Client', 'Client'),
    ]

    lawyer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='case_expenses'
    )
    case = models.ForeignKey(
        'cases.Case',
        on_delete=models.CASCADE,
        related_name='expenses'
    )
    title = models.CharField(max_length=200)
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    date = models.DateField()
    category = models.CharField(
        max_length=50,
        choices=EXPENSE_CATEGORIES,
        default='Other'
    )
    type = models.CharField(
        max_length=20,
        choices=EXPENSE_TYPES,
        default='Personal'
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-date', '-created_at']

    def __str__(self):
        return self.title


class CaseNote(models.Model):
    lawyer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='case_notes'
    )
    case = models.ForeignKey(
        'cases.Case',
        on_delete=models.CASCADE,
        related_name='notes'
    )
    content = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f'Note for {self.case.title}'